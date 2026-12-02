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
}
