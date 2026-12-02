import Foundation
import UserNotifications

enum NotificationKind: String, Sendable {
    case atTime
    case preReminder
}

/// A single planned local notification. Stable `id` per (day, prayer, kind) so re-planning is
/// deterministic and idempotent.
struct PlannedNotification: Equatable, Sendable, Identifiable {
    let id: String
    let prayer: Prayer
    let kind: NotificationKind
    let fireDate: Date
    let minutesBefore: Int
}

/// Pure, deterministic planning of which notifications to schedule from a run of daily timetables and
/// the user's preferences. Separated from the scheduling side-effects so it can be unit-tested
/// directly ("notification scheduling logic"). Honours iOS's 64-pending limit via `limit`.
enum NotificationPlanner {
    static func plan(
        timetables: [PrayerTimetable],
        preferences: NotificationPreferences,
        timeZone: TimeZone,
        now: Date,
        limit: Int = 60
    ) -> [PlannedNotification] {
        guard preferences.isEnabled else { return [] }

        var planned: [PlannedNotification] = []
        for timetable in timetables {
            let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
            for prayer in Prayer.salah where preferences.enabledPrayers.contains(prayer) {
                let time = timetable.time(for: prayer)

                if preferences.notifyAtTime, time > now {
                    planned.append(
                        PlannedNotification(
                            id: "\(dayKey).\(prayer.rawValue).atTime",
                            prayer: prayer,
                            kind: .atTime,
                            fireDate: time,
                            minutesBefore: 0
                        )
                    )
                }

                if preferences.preReminderMinutes > 0 {
                    let pre = time.addingTimeInterval(Double(-preferences.preReminderMinutes) * 60)
                    if pre > now {
                        planned.append(
                            PlannedNotification(
                                id: "\(dayKey).\(prayer.rawValue).pre",
                                prayer: prayer,
                                kind: .preReminder,
                                fireDate: pre,
                                minutesBefore: preferences.preReminderMinutes
                            )
                        )
                    }
                }
            }
        }

        return Array(
            planned
                .sorted { $0.fireDate < $1.fireDate }
                .prefix(limit)
        )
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
                isEnabled: fullAdhanAlarmEnabled && athanEnabled,
                timeZone: context.location.timeZone,
                now: now
            ),
            voice: athanVoice
        )

        let planned = NotificationPlanner.plan(
            timetables: timetables,
            preferences: context.notifications,
            timeZone: context.location.timeZone,
            now: now
        )

        for item in planned {
            let content = UNMutableNotificationContent()
            let name = String(localized: String.LocalizationValue(item.prayer.englishName))
            content.title = name
            switch item.kind {
            case .atTime:
                content.body = String(localized: "It's time for \(name).")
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
                } else {
                    content.sound = (athanEnabled ? Self.athanNotificationSound(for: item.prayer, voice: athanVoice) : nil) ?? .default
                }
            case .preReminder:
                content.body = String(localized: "\(name) in \(item.minutesBefore) minutes — time to prepare.")
                content.sound = .default
            }
            content.interruptionLevel = Self.interruptionLevel(for: item.kind)

            var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.fireDate)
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
    static let diagnosticPrefix = "diagnostic."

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

    /// How many 25-second segments the chaining prototype schedules, and the sounds it uses.
    ///
    /// **This is a measurement, not a feature.** `AGENTS.md` (Athan playback) rejects *"chaining
    /// several sounds together to approximate one"* as a way to deliver the adhan, and nothing
    /// here changes how a real prayer time sounds — the planner is untouched. What this answers is
    /// a question nobody could answer from documentation: whether iOS plays consecutive
    /// notification sounds back to back at all, or drops one that arrives while another is
    /// sounding. If it drops them, the approach is dead and the rule needs no revisiting.
    ///
    /// Three segments rather than the seven a full adhan would need, because three is enough to
    /// hear a gap and costs 1.8 MB instead of 4.
    static let chainSegments = ["athan_chain_01.caf", "athan_chain_02.caf", "athan_chain_03.caf"]

    /// Schedules the segments 25 seconds apart, starting after `delay`.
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

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, delay + Double(index) * 25),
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
