import XCTest
import UserNotifications
@testable import Niyyah

/// Tests for `NotificationPlanner.plan` — the pure decision of *what* to schedule. No system calls.
final class NotificationSchedulingTests: XCTestCase {

    private let engine = NiyyahEngine()
    private let context = SharedPrayerContext(location: .placeholder)
    private var tz: TimeZone { context.location.timeZone }

    private func instant(_ hour: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        return calendar.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: hour))!
    }

    private func timetables(days: Int, from now: Date) -> [PrayerTimetable] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        return (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { return nil }
            return engine.timetable(for: date, context: context)
        }
    }

    func testDisabledProducesNothing() {
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 3, from: instant(0)),
            preferences: NotificationPreferences(isEnabled: false),
            timeZone: tz,
            now: instant(0)
        )
        XCTAssertTrue(plan.isEmpty)
    }

    func testAllPlannedAreInTheFutureAndSorted() {
        let now = instant(9)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 2, from: now),
            preferences: NotificationPreferences(isEnabled: true, notifyAtTime: true, preReminderMinutes: 0),
            timeZone: tz,
            now: now
        )
        XCTAssertFalse(plan.isEmpty)
        XCTAssertTrue(plan.allSatisfy { $0.fireDate > now })
        XCTAssertEqual(plan, plan.sorted { $0.fireDate < $1.fireDate })
        XCTAssertTrue(plan.allSatisfy { $0.kind == .atTime })
    }

    func testPreReminderCreatesPairedEarlierNotifications() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 1, from: now),
            preferences: NotificationPreferences(isEnabled: true, enabledPrayers: [.fajr], notifyAtTime: true, preReminderMinutes: 15),
            timeZone: tz,
            now: now
        )
        let atTime = plan.first { $0.kind == .atTime && $0.prayer == .fajr }
        let pre = plan.first { $0.kind == .preReminder && $0.prayer == .fajr }
        XCTAssertNotNil(atTime)
        XCTAssertNotNil(pre)
        XCTAssertEqual(atTime!.fireDate.timeIntervalSince(pre!.fireDate), 15 * 60, accuracy: 1)
    }

    func testOnlyEnabledPrayersAreScheduled() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 2, from: now),
            preferences: NotificationPreferences(isEnabled: true, enabledPrayers: [.maghrib], notifyAtTime: true, preReminderMinutes: 0),
            timeZone: tz,
            now: now
        )
        XCTAssertFalse(plan.isEmpty)
        XCTAssertTrue(plan.allSatisfy { $0.prayer == .maghrib })
    }

    func testSunriseIsNeverScheduled() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 3, from: now),
            preferences: NotificationPreferences(isEnabled: true, enabledPrayers: Set(Prayer.allCases), notifyAtTime: true, preReminderMinutes: 10),
            timeZone: tz,
            now: now
        )
        XCTAssertFalse(plan.contains { $0.prayer == .sunrise })
    }

    func testLimitIsRespectedAndIdsStable() {
        let now = instant(0)
        let tt = timetables(days: 5, from: now)
        let prefs = NotificationPreferences(isEnabled: true, notifyAtTime: true, preReminderMinutes: 10)
        let plan = NotificationPlanner.plan(timetables: tt, preferences: prefs, timeZone: tz, now: now, limit: 4)
        XCTAssertLessThanOrEqual(plan.count, 4)

        let planAgain = NotificationPlanner.plan(timetables: tt, preferences: prefs, timeZone: tz, now: now, limit: 4)
        XCTAssertEqual(plan.map(\.id), planAgain.map(\.id))
    }

    // MARK: - How insistent each kind is allowed to be

    func testThePrayerTimeItselfIsTimeSensitive() {
        // A prayer time means something at one moment and nothing twenty minutes later, which is
        // what Time Sensitive is for: it may reach someone who has Focus on. Pinned because the
        // entitlement in project.yml and this line only mean anything together — drop either and
        // the notification quietly goes back to being suppressible, with nothing failing.
        XCTAssertEqual(NotificationScheduler.interruptionLevel(for: .atTime), .timeSensitive)
    }

    func testThePrepareReminderStaysAnOrdinaryAlert() {
        // Deliberate restraint. A "in 20 minutes" nudge is a convenience, not a moment, and an app
        // whose every reminder overrides Focus is an app whose notifications get switched off.
        XCTAssertEqual(NotificationScheduler.interruptionLevel(for: .preReminder), .active)
    }

    // MARK: - Diagnostics must never look like a prayer

    /// `reschedule` no longer clears every pending notification — it spares anything whose
    /// identifier starts with the diagnostic prefix, so a chain queued by the internal testing
    /// screen survives the reschedule that runs on every foreground. That is only safe while no
    /// planned notification can carry such an identifier.
    func testNoPlannedNotificationLooksLikeADiagnostic() {
        let now = instant(0)
        let planned = NotificationPlanner.plan(
            timetables: timetables(days: 7, from: now),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: true, preReminderMinutes: 20
            ),
            timeZone: tz,
            now: now
        )
        XCTAssertFalse(planned.isEmpty, "nothing planned, so the check would pass vacuously")
        for item in planned {
            XCTAssertFalse(
                item.id.hasPrefix(NotificationScheduler.diagnosticPrefix),
                "\(item.id) would survive a reschedule and then fire as a stale prayer"
            )
        }
    }

    /// And the chain's own identifiers must be distinct from one another, or three notifications
    /// would collapse into one and the experiment would report success having played once.
    func testTheChainSegmentsAreDistinct() {
        XCTAssertEqual(
            Set(NotificationScheduler.chainSegments).count,
            NotificationScheduler.chainSegments.count,
            "two segments share a sound file"
        )
    }

    // MARK: - Chained at-time notifications

    /// The default is one notification per prayer, exactly as before chaining existed.
    ///
    /// Pinned because every caller that does not opt in must keep the old behaviour: chaining is
    /// additive, and a planner that silently started segmenting everything would exhaust the
    /// 64-request budget in a day and a half.
    func testWithoutASegmentCountEveryPrayerGetsOneNotification() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 1, from: now),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
            ),
            timeZone: tz,
            now: now
        )
        XCTAssertFalse(plan.isEmpty)
        for item in plan {
            XCTAssertEqual(item.segmentCount, 1, "\(item.id) was segmented without being asked for")
            XCTAssertFalse(item.isChained)
        }
    }

    /// A chained prayer fires its segments consecutively, one segment-length apart, in order.
    ///
    /// The spacing is the whole mechanism: 29 seconds of audio followed by the next segment 29
    /// seconds later is what makes the recitation continue rather than restart or overlap.
    func testAChainedPrayerFiresItsSegmentsBackToBack() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 1, from: now),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
            ),
            timeZone: tz,
            now: now,
            segmentCount: { $0 == .fajr ? 7 : 1 }
        )

        let fajr = plan.filter { $0.prayer == .fajr && $0.kind == .atTime }
        XCTAssertEqual(fajr.count, 7, "the Fajr chain was not planned whole")

        let ordered = fajr.sorted { $0.segmentIndex < $1.segmentIndex }
        XCTAssertEqual(ordered.map(\.segmentIndex), Array(0..<7))
        for (previous, next) in zip(ordered, ordered.dropFirst()) {
            XCTAssertEqual(
                next.fireDate.timeIntervalSince(previous.fireDate),
                NotificationPlanner.segmentSeconds,
                accuracy: 0.001,
                "segment \(next.segmentIndex) does not follow on from \(previous.segmentIndex)"
            )
        }

        // Every other prayer is untouched by Fajr being chained.
        for prayer in Prayer.salah where prayer != .fajr {
            XCTAssertEqual(plan.filter { $0.prayer == prayer && $0.kind == .atTime }.count, 1)
        }
    }

    /// Segment zero keeps the identifier the unchained plan always used.
    ///
    /// `AdhanAlarmPlanner` matched on `"<day>.<prayer>.atTime"`, and a pending request scheduled by
    /// a previous version carries that identifier too. Changing it would orphan yesterday's
    /// notification instead of replacing it.
    func testTheLeadSegmentKeepsTheHistoricalIdentifier() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 1, from: now),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
            ),
            timeZone: tz,
            now: now,
            segmentCount: { $0 == .fajr ? 7 : 1 }
        )

        let lead = plan.first { $0.prayer == .fajr && $0.segmentIndex == 0 }
        XCTAssertNotNil(lead)
        XCTAssertTrue(lead?.id.hasSuffix(".fajr.atTime") == true, "got \(lead?.id ?? "nil")")
        XCTAssertTrue(lead?.isLeadSegment == true)

        // And the rest are distinct from it and from each other, or they would overwrite one
        // another as they were added and the adhan would be a single segment.
        let ids = plan.filter { $0.prayer == .fajr && $0.kind == .atTime }.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "two Fajr segments share an identifier")
    }

    /// A chain is never scheduled in part.
    ///
    /// This is the rule that makes chaining safe at all. With a budget too small for the whole
    /// chain the planner must drop it entirely rather than schedule the opening and let the adhan
    /// stop mid-phrase — which, under a flat `prefix(limit)`, is exactly what would happen.
    func testAChainIsNeverTruncatedByTheBudget() {
        let now = instant(0)
        for limit in 1...20 {
            let plan = NotificationPlanner.plan(
                timetables: timetables(days: 7, from: now),
                preferences: NotificationPreferences(
                    isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
                ),
                timeZone: tz,
                now: now,
                limit: limit,
                segmentCount: { $0 == .fajr ? 7 : 1 }
            )

            XCTAssertLessThanOrEqual(plan.count, limit, "budget \(limit) was exceeded")

            // Group by the chain each segment belongs to and assert each group is whole.
            // Keyed on the lead segment's identifier, derived exactly rather than by string
            // replacement: segment zero *is* the lead id, and segment n is that id plus ".n".
            let chains = Dictionary(grouping: plan.filter(\.isChained)) { item in
                item.segmentIndex == 0
                    ? item.id
                    : String(item.id.dropLast(".\(item.segmentIndex)".count))
            }
            for (_, segments) in chains {
                XCTAssertEqual(
                    segments.count,
                    segments.first?.segmentCount,
                    "budget \(limit) scheduled a partial adhan"
                )
                XCTAssertEqual(
                    Set(segments.map(\.segmentIndex)).count,
                    segments.count,
                    "budget \(limit) duplicated a segment"
                )
            }
        }
    }

    /// A chain that does not fit must not cost the smaller notifications their place.
    ///
    /// The budget loop deliberately uses `continue` rather than `break`: a seven-segment Fajr that
    /// is two slots too large should be skipped over, not end the planning, or a single-clip
    /// Maghrib later the same day would be dropped for no reason.
    func testASkippedChainDoesNotBlockLaterSinglePrayers() {
        let now = instant(0)
        let plan = NotificationPlanner.plan(
            timetables: timetables(days: 1, from: now),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
            ),
            timeZone: tz,
            now: now,
            // Room for the four single clips but never for the seven-segment chain.
            limit: 4,
            segmentCount: { $0 == .fajr ? 7 : 1 }
        )

        XCTAssertEqual(plan.count, 4)
        XCTAssertTrue(plan.allSatisfy { $0.prayer != .fajr }, "a partial Fajr was scheduled")
        XCTAssertEqual(Set(plan.map(\.prayer)).count, 4, "the same prayer was planned twice")
    }

    /// The bundled Fajr segment names match the count the voice declares, and are distinct.
    ///
    /// A mismatch here is the failure that `AthanAudio.chainSoundFilenames` turns into "no chain
    /// at all", so it would be silent rather than loud — the Fajr adhan would quietly revert to
    /// the short clip and nothing would say why.
    func testTheFajrChainNamesAreConsistent() {
        let voice = AthanVoice.default
        let names = voice.fajrChainNames
        XCTAssertEqual(names.count, voice.fajrChainSegmentCount)
        XCTAssertEqual(Set(names).count, names.count, "two segments share a resource name")
        XCTAssertEqual(names.first, "athan_chain_fajr_01")
        XCTAssertEqual(names.last, "athan_chain_fajr_07")
        // Only Fajr is chained; the other four must report no segments at all, or the planner
        // would try to chain a prayer with one file and schedule nothing for it.
        for prayer in Prayer.salah where prayer != .fajr {
            XCTAssertTrue(voice.chainNames(for: prayer).isEmpty, "\(prayer) claims a chain")
        }
    }
}
