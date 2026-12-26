import Foundation
import UserNotifications

enum NotificationKind: String, Sendable {
    case atTime
    case preReminder
}

/// A single planned local notification. Stable `id` per (day, prayer, kind) so re-planning is
/// deterministic and idempotent.
///
/// `segmentIndex` and `segmentCount` exist because an at-time notification may be one of several
/// consecutive pieces of a single adhan — see `NotificationPlanner` for why. For everything else
/// they are `0` and `1`, which is the ordinary single-notification case.
struct PlannedNotification: Equatable, Sendable, Identifiable {
    let id: String
    let prayer: Prayer
    let kind: NotificationKind
    let fireDate: Date
    let minutesBefore: Int
    let segmentIndex: Int
    let segmentCount: Int

    init(
        id: String,
        prayer: Prayer,
        kind: NotificationKind,
        fireDate: Date,
        minutesBefore: Int,
        segmentIndex: Int = 0,
        segmentCount: Int = 1
    ) {
        self.id = id
        self.prayer = prayer
        self.kind = kind
        self.fireDate = fireDate
        self.minutesBefore = minutesBefore
        self.segmentIndex = segmentIndex
        self.segmentCount = segmentCount
    }

    /// Whether this notification is one piece of a longer recitation rather than the whole of it.
    var isChained: Bool { segmentCount > 1 }

    /// Whether this is the piece that carries the announcement a person reads.
    ///
    /// Only the first segment says "It's time for Fajr". The rest exist to carry audio, and
    /// repeating the sentence seven times would be the notification equivalent of the looping the
    /// alarm was withdrawn for.
    var isLeadSegment: Bool { segmentIndex == 0 }
}

/// Pure, deterministic planning of which notifications to schedule from a run of daily timetables and
/// the user's preferences. Separated from the scheduling side-effects so it can be unit-tested
/// directly ("notification scheduling logic"). Honours iOS's 64-pending limit via `limit`.
enum NotificationPlanner {

    /// How long one chained segment of audio runs, and therefore how far apart the segments fire.
    ///
    /// 29 seconds, not 30. iOS silently falls back to the default chime for a custom notification
    /// sound of 30 seconds or more, and "silently" is the operative word — there is no error to
    /// notice, just the wrong sound at Fajr. One second of headroom costs nothing.
    static let segmentSeconds: TimeInterval = 29

    /// Plans the notifications for a run of daily timetables.
    ///
    /// `segmentCount` says how many consecutive notifications a prayer's at-time announcement is
    /// cut into. One is the ordinary case: a single trimmed clip, which is what Dhuhr through Isha
    /// get. More than one chains the segments `segmentSeconds` apart so the recitation continues
    /// across them, which is how the full Fajr adhan is delivered now that the `AlarmKit` path has
    /// been withdrawn (see `FeatureFlags.prayerTimeAlarm`).
    ///
    /// Passed in rather than read from the bundle so this stays pure and testable. The caller
    /// resolves it from `AthanAudio.chainSoundFilenames`, which returns nothing unless every
    /// segment is actually present.
    ///
    /// **Chains are atomic.** A group is taken whole or not at all, which is the one rule that
    /// makes chaining safe: `prefix(limit)` over a flat list would happily schedule segments one
    /// to four of a seven-segment Fajr and drop the rest, and the adhan would stop mid-phrase
    /// every morning once the budget ran low. Whole groups in fire-date order instead, so the
    /// coverage shortens by a day rather than the recitation breaking.
    ///
    /// `limit` is 60 against iOS's hard ceiling of 64 pending requests. The four spare slots are
    /// for the diagnostics chain the internal testing screen schedules, which is kept across a
    /// reschedule and would otherwise be competing for the same budget.
    static func plan(
        timetables: [PrayerTimetable],
        preferences: NotificationPreferences,
        timeZone: TimeZone,
        now: Date,
        limit: Int = 60,
        segmentCount: (Prayer) -> Int = { _ in 1 }
    ) -> [PlannedNotification] {
        guard preferences.isEnabled else { return [] }

        // Each element is one indivisible unit of scheduling: a pre-reminder on its own, or every
        // segment of one prayer's at-time announcement together.
        var groups: [[PlannedNotification]] = []

        for timetable in timetables {
            let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
            for prayer in Prayer.salah where preferences.enabledPrayers.contains(prayer) {
                let time = timetable.time(for: prayer)

                if preferences.notifyAtTime, time > now {
                    let count = max(1, segmentCount(prayer))
                    let segments = (0..<count).map { index in
                        PlannedNotification(
                            // Segment zero keeps the historical identifier exactly. Anything that
                            // matched on "<day>.<prayer>.atTime" — the alarm planner did — still
                            // matches, and a build upgrading from one scheme to the other does not
                            // orphan yesterday's pending request.
                            id: index == 0
                                ? "\(dayKey).\(prayer.rawValue).atTime"
                                : "\(dayKey).\(prayer.rawValue).atTime.\(index)",
                            prayer: prayer,
                            kind: .atTime,
                            fireDate: time.addingTimeInterval(Double(index) * segmentSeconds),
                            minutesBefore: 0,
                            segmentIndex: index,
                            segmentCount: count
                        )
                    }
                    groups.append(segments)
                }

                if preferences.preReminderMinutes > 0 {
                    let pre = time.addingTimeInterval(Double(-preferences.preReminderMinutes) * 60)
                    if pre > now {
                        groups.append([
                            PlannedNotification(
                                id: "\(dayKey).\(prayer.rawValue).pre",
                                prayer: prayer,
                                kind: .preReminder,
                                fireDate: pre,
                                minutesBefore: preferences.preReminderMinutes
                            )
                        ])
                    }
                }
            }
        }

        var planned: [PlannedNotification] = []
        // Sorted by when the group *starts*, so the nearest prayer is always scheduled first and
        // the budget runs out at the far end of the week rather than tomorrow morning.
        for group in groups.sorted(by: { ($0.first?.fireDate ?? .distantFuture) < ($1.first?.fireDate ?? .distantFuture) }) {
            guard planned.count + group.count <= limit else {
                // Not `break`: a later group may still be small enough to fit. A seven-segment Fajr
                // that does not fit should not also cost Maghrib its single clip.
                continue
            }
            planned.append(contentsOf: group)
        }

        return planned.sorted { $0.fireDate < $1.fireDate }
    }
}

/// Registers the planned notifications with the system. Owns all of the app's notifications, so a
/// reschedule can safely clear and re-add. `@MainActor` for simplicity; all calls are lightweight.
@MainActor
final class NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    /// Owned here rather than by `AppModel` because the two schedulers plan from the same
    /// timetables and must agree about which prayers they are each responsible for sounding.
    private let alarms = AdhanAlarmScheduler()
    private let engine = NiyyahEngine()

    func currentStatus() async -> UNAuthorizationStatus {
        // Bridge the completion API so only the Sendable `authorizationStatus` crosses back.
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Recomputes and re-registers notifications for the next `days` days from the shared context.
    /// `athanEnabled` mirrors `SettingsStore.athanEnabled` (an app-level, non-shared preference, so it
    /// isn't part of `SharedPrayerContext`) — when off, at-time notifications fall back to the default
    /// system sound instead of the athan clip, matching the same switch that gates in-app playback.
    ///
    /// `fullAdhanAlarmEnabled` mirrors `SettingsStore.fullAdhanAlarmEnabled` and additionally
    /// registers an `AlarmKit` alarm at each prayer time, on iOS 26 and later. Where one of those is
    /// accepted the at-time notification for that prayer is scheduled **silently**, so the prayer is
    /// announced once rather than twice. See `AdhanAlarmPlanner` for why an alarm is needed at all.
    func reschedule(
        context: SharedPrayerContext,
        athanEnabled: Bool = true,
        athanVoice: AthanVoice = .default,
        fullAdhanAlarmEnabled: Bool = false,
        now: Date = Date(),
        days: Int = 7
    ) async {
        await removeEverythingExceptDiagnostics()
        guard context.notifications.isEnabled else {
            // Prayer alerts off takes the alarms with it. An alarm is the at-time notification
            // in a louder form, never a second reminder that outlives the switch governing it.
            alarms.cancelAll()
            return
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = context.location.timeZone

        let timetables: [PrayerTimetable] = (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { return nil }
            return engine.timetable(for: date, context: context)
        }

        // Alarms are registered first because which of them the system *accepts* decides which
        // at-time notifications have to go quiet. `AdhanAlarmPlanner` explains why both exist;
        // the returned set is only ever the alarms that really were scheduled.
        let alarmed = await alarms.replaceAll(
            with: AdhanAlarmPlanner.plan(
                timetables: timetables,
                preferences: context.notifications,
                // `FeatureFlags.prayerTimeAlarm` is the withdrawal of the alarm path, and it is
                // enforced here rather than only in More's UI. Hiding the switch alone would leave
                // every internal tester who had already turned it on still being woken by a
                // full-screen alarm, with no control left to turn it off.
                isEnabled: FeatureFlags.prayerTimeAlarm && fullAdhanAlarmEnabled && athanEnabled,
                timeZone: context.location.timeZone,
                now: now
            ),
            voice: athanVoice
        )

        // Resolved once, outside the planner, so the planner stays pure. `chainSoundFilenames`
        // returns an empty array unless every segment of that prayer's recitation is in the
        // bundle, so a build missing one file plans single clips rather than a broken chain.
        let chains: [Prayer: [String]] = Dictionary(
            uniqueKeysWithValues: Prayer.salah.map { prayer in
                let segments = athanEnabled
                    ? AthanAudio.chainSoundFilenames(for: prayer, voice: athanVoice)
                    : []
                return (prayer, segments)
            }
        )

        let planned = NotificationPlanner.plan(
            timetables: timetables,
            preferences: context.notifications,
            timeZone: context.location.timeZone,
            now: now,
            segmentCount: { prayer in max(1, chains[prayer]?.count ?? 1) }
        )

        for item in planned {
            let content = UNMutableNotificationContent()
            let name = String(localized: String.LocalizationValue(item.prayer.englishName))
            content.title = name
            // Every segment of one prayer shares a thread, so iOS stacks them into a single
            // expandable group on the Lock Screen instead of seven separate banners. Without this
            // the full Fajr adhan would arrive as a wall of notifications, which is its own kind of
            // noise and would be read — fairly — as the app spamming.
            if item.isChained {
                content.threadIdentifier = "\(item.prayer.rawValue).adhan"
            }
            switch item.kind {
            case .atTime:
                content.body = item.isLeadSegment
                    ? String(localized: "It's time for \(name).")
                    : ""
                // The at-time notification IS the call to prayer for anyone who isn't already in the
                // app when it fires — see AthanPlayer's doc comment for why the full recitation can
                // only play in-app. This is a short (<30s, Apple's hard cap for custom notification
                // sounds — anything longer silently falls back to the default chime) trimmed clip in a
                // notification-compatible format (WAV; iOS doesn't accept mp3 here).
                if alarmed.contains(item.id) {
                    // An accepted alarm sounds at this same instant, so the notification goes
                    // silent rather than announcing the prayer twice over. The banner is kept:
                    // it is what remains on the Lock Screen once the alarm has been stopped.
                    content.sound = nil
                } else if item.isChained,
                          let segments = chains[item.prayer],
                          segments.indices.contains(item.segmentIndex) {
                    let segment = segments[item.segmentIndex]
                    // This segment's own 29 seconds of the recitation. Consecutive segments fire
                    // 29 seconds apart, so on a locked phone — which is the Fajr case — the adhan
                    // continues across them rather than being cut off when one banner retracts.
                    content.sound = UNNotificationSound(named: UNNotificationSoundName(segment))
                } else {
                    content.sound = (athanEnabled ? Self.athanNotificationSound(for: item.prayer, voice: athanVoice) : nil) ?? .default
                }
            case .preReminder:
                content.body = String(localized: "\(name) in \(item.minutesBefore) minutes — time to prepare.")
                content.sound = .default
            }
            content.interruptionLevel = Self.interruptionLevel(for: item.kind)

            // `.second` is in the set deliberately, and it is load-bearing for chained segments.
            // The components used to stop at `.minute`, which is fine for one notification at a
            // prayer time but silently collapses a chain: segments 29 and 58 seconds past the hour
            // both round to the same minute, so iOS would fire all seven at once and play one of
            // them. A prayer time itself is minute-precise, so segment zero is unaffected.
            var components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: item.fireDate
            )
            components.timeZone = context.location.timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                center.add(request) { _ in continuation.resume() }
            }
        }
    }

    func cancelAll() {
        // Everything, diagnostics included: switching prayer alerts off should leave the phone
        // quiet, not leave a test chain still queued.
        center.removeAllPendingNotificationRequests()
    }

    // MARK: - Diagnostics

    /// Identifier prefix for notifications the internal testing screen scheduled.
    ///
    /// Deliberately not of the planner's `"<day>.<prayer>.<kind>"` shape, so a diagnostic can never
    /// be mistaken for a prayer's — the alarm scheduler keys its own test off the same principle.
    /// `nonisolated` because a `static` on a `@MainActor` class is main-actor isolated by default,
    /// and the tests read it from a nonisolated autoclosure inside `XCTAssert`. Same reason as
    /// `interruptionLevel` below: this is a constant, and making a test hop to the main actor to
    /// read a constant is ceremony for nothing. Caught by CI on 14 December 2026.
    nonisolated static let diagnosticPrefix = "diagnostic."

    /// Clears the day's planned notifications while sparing anything the testing screen queued.
    ///
    /// A reschedule runs on every foreground. Without this, scheduling a chain of adhan segments
    /// and then switching back to Rahmah to watch for them would delete the very thing being
    /// tested, and it would look exactly like iOS having dropped them — which is the question the
    /// test exists to answer.
    private func removeEverythingExceptDiagnostics() async {
        let pending = await center.pendingNotificationRequests()
        let doomed = pending.map(\.identifier).filter { !$0.hasPrefix(Self.diagnosticPrefix) }
        guard !doomed.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: doomed)
    }

    /// The segments the internal testing screen schedules, and the sounds it uses.
    ///
    /// These are now **the same files a real Fajr uses**, which they were not when this was a
    /// three-clip prototype cut specially for the experiment. That change is the point: the test
    /// used to answer "does iOS play consecutive notification sounds back to back at all", a
    /// question about the mechanism. It now answers "does *this* Fajr sound right", a question
    /// about the thing that ships. Testing a facsimile was the right call while chaining was
    /// forbidden; it is the wrong call now that chaining is how the adhan is delivered.
    ///
    /// `nonisolated` for the same reason as `diagnosticPrefix`.
    nonisolated static var chainSegments: [String] {
        AthanVoice.default.fajrChainNames.map { "\($0).caf" }
    }

    /// Schedules the segments `NotificationPlanner.segmentSeconds` apart, starting after `delay`.
    ///
    /// Returns the number the system accepted. Fewer than `chainSegments.count` is itself an
    /// answer: the pending-notification budget is 64 and the planner already uses up to 60.
    func scheduleAdhanChainTest(startingIn delay: TimeInterval) async -> Int {
        cancelAdhanChainTest()

        var accepted = 0
        for (index, sound) in Self.chainSegments.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Adhan chain test")
            content.body = String(localized: "Segment \(index + 1) of \(Self.chainSegments.count)")
            content.sound = UNNotificationSound(named: UNNotificationSoundName(sound))
            content.interruptionLevel = .timeSensitive
            // Mirrors what a real chained prayer does, so the test shows the same stacked banner
            // the shipped Fajr produces rather than a row of separate ones.
            content.threadIdentifier = "\(Self.diagnosticPrefix)chain"

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, delay + Double(index) * NotificationPlanner.segmentSeconds),
                repeats: false
            )
            let request = UNNotificationRequest(
                identifier: "\(Self.diagnosticPrefix)chain.\(index)",
                content: content,
                trigger: trigger
            )
            do {
                try await center.add(request)
                accepted += 1
            } catch {
                continue
            }
        }
        return accepted
    }

    func cancelAdhanChainTest() {
        center.removePendingNotificationRequests(
            withIdentifiers: Self.chainSegments.indices.map { "\(Self.diagnosticPrefix)chain.\($0)" }
        )
    }

    /// Whether this device can raise a prayer-time alarm, and whether it has been allowed to.
    ///
    /// Surfaced here rather than letting a view hold its own `AdhanAlarmScheduler`, so there is
    /// exactly one object talking to `AlarmKit` and no second one able to cancel the first's
    /// work. See `AdhanAlarmScheduler` for why permission is never requested implicitly.
    var adhanAlarmAuthorization: AdhanAlarmAuthorization { alarms.authorization }

    func requestAdhanAlarmAuthorization() async -> AdhanAlarmAuthorization {
        await alarms.requestAuthorization()
    }

    /// Schedules the diagnostics alarm, for the internal-build testing screen.
    ///
    /// Routed through here for the same reason the authorization calls are: one object talks to
    /// `AlarmKit`, so nothing else can cancel its work. See `AdhanAlarmScheduler.scheduleTest`.
    func scheduleAdhanTestAlarm(
        prayer: Prayer,
        after delay: TimeInterval,
        voice: AthanVoice
    ) async -> AdhanAlarmScheduler.TestOutcome {
        await alarms.scheduleTest(prayer: prayer, after: delay, voice: voice)
    }

    func cancelAdhanTestAlarm() {
        alarms.cancelTest()
    }

    /// How insistent a notification of this kind is allowed to be.
    ///
    /// A prayer time is the textbook case for Time Sensitive: it means something at one moment and
    /// nothing twenty minutes later, so it may break through Focus and Do Not Disturb if the person
    /// allows it. The entitlement is free and self-granted, unlike Critical Alerts, which needs
    /// Apple's permission, exists for health and safety, and would be wrong to ask for here.
    ///
    /// The "in 20 minutes, time to prepare" nudge deliberately stays ordinary. It is a convenience,
    /// not a moment, and a reminder that overrides Focus is how an app's notifications get switched
    /// off altogether.
    ///
    /// Worth being clear about what this does *not* do: it is not a fix for the athan being cut
    /// short. iOS stops a notification sound when its banner retracts, so on an unlocked phone an
    /// 18-second clip is heard for about seven; locked, it plays to its end. No interruption level
    /// changes that.
    ///
    /// This comment used to end *"nothing in the app controls that"*, which was wrong, and was
    /// corrected when a device owner pointed at an app that plays the adhan in full. Nothing about
    /// a *notification* controls it — the fix is to not use one. See `AdhanAlarmScheduler`.
    ///
    /// A mapping rather than a line inside the scheduling loop, so the choice can be asserted
    /// without standing up a notification centre. `nonisolated` because a `static` on a `@MainActor`
    /// class is main-actor-isolated by default, which would make the tests hop to the main actor to
    /// read what is only a constant.
    nonisolated static func interruptionLevel(for kind: NotificationKind) -> UNNotificationInterruptionLevel {
        switch kind {
        case .atTime: .timeSensitive
        case .preReminder: .active
        }
    }

    /// A short athan clip bundled specifically as a notification sound — a *different* file from
    /// `AthanPlayer`'s: iOS local notifications only accept Linear PCM in WAV/AIFF/CAF (not mp3), and
    /// silently fall back to the default chime for anything 30 seconds or longer, so this has to be
    /// its own pre-trimmed, pre-converted asset rather than reusing the in-app playback file.
    ///
    /// Trimmed to 18.2 seconds, which is not an arbitrary number: it is the clip's own second natural
    /// pause, with the reverb faded out across the silence after it. The length was chosen to end on
    /// a phrase rather than to fit a limit. On a locked phone the recitation is heard to that point
    /// and stops cleanly; on an unlocked one iOS retracts the banner after a few seconds and cuts the
    /// sound wherever it happens to be. That is a property of notifications, not of the clip or of
    /// this app: `AdhanAlarmScheduler` escapes it by scheduling an alarm instead, and when one is
    /// accepted for a prayer this sound is replaced by silence rather than competing with it.
    ///
    /// The per-prayer lookup exists because Fajr's adhan includes *aṣ-ṣalātu khayrun min an-nawm*
    /// and the other four do not, and the notification is the version most people actually hear at
    /// Fajr, since the app is rarely open at that hour. **The two bundled files do not currently
    /// differ**: subtracting one from the other leaves silence to within a single bit, so the Fajr
    /// entry is at present a second copy of the same recitation. The mapping is kept because it is
    /// where a genuine Fajr recording belongs once one is licensed; until then this comment should
    /// not be read as a claim about what Fajr sounds like.
    private static func athanNotificationSound(
        for prayer: Prayer, voice: AthanVoice
    ) -> UNNotificationSound? {
        AthanAudio.notificationSoundFilename(for: prayer, voice: voice)
            .map { UNNotificationSound(named: UNNotificationSoundName($0)) }
    }
}
