import XCTest
@testable import Niyyah

/// Tests for the prayer-time adhan alarm — the decision of *what* to schedule, and the identity
/// scheme that lets it coexist with the notification it replaces. No `AlarmKit` calls: the framework
/// is iOS 26 only and CI's simulators are not, which is precisely why `AdhanAlarmPlanner` is a
/// separate type from `AdhanAlarmScheduler`.
final class AdhanAlarmTests: XCTestCase {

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

    private func plan(
        days: Int = 2,
        from now: Date,
        isEnabled: Bool = true,
        preferences: NotificationPreferences = NotificationPreferences(
            isEnabled: true, notifyAtTime: true, preReminderMinutes: 0
        ),
        limit: Int = AdhanAlarmPlanner.defaultLimit
    ) -> [PlannedAdhanAlarm] {
        AdhanAlarmPlanner.plan(
            timetables: timetables(days: days, from: now),
            preferences: preferences,
            isEnabled: isEnabled,
            timeZone: tz,
            now: now,
            limit: limit
        )
    }

    // MARK: - Every gate the notification passes, and then its own

    func testTheSwitchBeingOffProducesNoAlarms() {
        XCTAssertTrue(plan(from: instant(0), isEnabled: false).isEmpty)
    }

    /// The alarm is a louder at-time notification, not a second reminder. Turning prayer alerts off
    /// has to take it with them, or someone who silenced Rahmah would be woken by it anyway.
    func testPrayerAlertsBeingOffProducesNoAlarms() {
        let plan = plan(
            from: instant(0),
            preferences: NotificationPreferences(isEnabled: false, notifyAtTime: true)
        )
        XCTAssertTrue(plan.isEmpty)
    }

    /// Someone who wants only the "in 20 minutes" nudge and no alert at the time itself must not be
    /// given an alarm at the time itself.
    func testAtTimeAlertsBeingOffProducesNoAlarms() {
        let plan = plan(
            from: instant(0),
            preferences: NotificationPreferences(
                isEnabled: true, notifyAtTime: false, preReminderMinutes: 20
            )
        )
        XCTAssertTrue(plan.isEmpty)
    }

    func testOnlyEnabledPrayersGetAnAlarm() {
        let plan = plan(
            from: instant(0),
            preferences: NotificationPreferences(
                isEnabled: true,
                enabledPrayers: [.maghrib],
                notifyAtTime: true,
                preReminderMinutes: 0
            )
        )
        XCTAssertFalse(plan.isEmpty)
        XCTAssertTrue(plan.allSatisfy { $0.prayer == .maghrib })
    }

    /// Sunrise is not a prayer and never notifies; it must not acquire an alarm by the back door.
    func testSunriseNeverGetsAnAlarm() {
        let plan = plan(
            days: 3,
            from: instant(0),
            preferences: NotificationPreferences(
                isEnabled: true,
                enabledPrayers: Set(Prayer.allCases),
                notifyAtTime: true,
                preReminderMinutes: 0
            )
        )
        XCTAssertFalse(plan.isEmpty)
        XCTAssertFalse(plan.contains { $0.prayer == .sunrise })
    }

    func testEveryAlarmIsInTheFutureAndInOrder() {
        let now = instant(9)
        let plan = plan(from: now)
        XCTAssertFalse(plan.isEmpty)
        XCTAssertTrue(plan.allSatisfy { $0.fireDate > now })
        XCTAssertEqual(plan, plan.sorted { $0.fireDate < $1.fireDate })
    }

    // MARK: - The limit

    /// Apple documents no per-app alarm cap, so the planner asks for few and refreshes often. What
    /// matters is that trimming keeps the *soonest* alarms: dropping tonight's Maghrib in favour of
    /// one three days out would be the worst possible way to spend the budget.
    func testTheLimitKeepsTheEarliestAlarms() {
        let now = instant(0)
        let full = plan(days: 5, from: now, limit: .max)
        let trimmed = plan(days: 5, from: now, limit: 4)
        XCTAssertGreaterThan(full.count, 4)
        XCTAssertEqual(trimmed.count, 4)
        XCTAssertEqual(trimmed, Array(full.prefix(4)))
    }

    func testTheDefaultLimitIsTwoDaysOfPrayers() {
        // Shorter than the notification window on purpose; see `AdhanAlarmPlanner.defaultLimit`.
        XCTAssertEqual(AdhanAlarmPlanner.defaultLimit, 10)
        XCTAssertLessThan(AdhanAlarmPlanner.defaultLimit, 60)
    }

    func testAZeroLimitProducesNothingRatherThanCrashing() {
        XCTAssertTrue(plan(from: instant(0), limit: 0).isEmpty)
        XCTAssertTrue(plan(from: instant(0), limit: -5).isEmpty)
    }

    // MARK: - The shared key, which is the whole reason the prayer is not announced twice

    /// **The invariant this feature stands on.** `NotificationScheduler` silences an at-time
    /// notification by asking whether the accepted-alarm set contains that notification's `id`. If
    /// the planners ever disagreed about how to spell a key, nothing would match, every silencing
    /// would quietly fail, and each prayer would arrive as an alarm *and* a chime at the same
    /// instant. That failure is invisible in code review and obvious on a device at Fajr.
    func testAlarmKeysAreExactlyTheAtTimeNotificationIDs() {
        let now = instant(0)
        let preferences = NotificationPreferences(
            isEnabled: true, notifyAtTime: true, preReminderMinutes: 15
        )
        let alarms = AdhanAlarmPlanner.plan(
            timetables: timetables(days: 2, from: now),
            preferences: preferences,
            isEnabled: true,
            timeZone: tz,
            now: now,
            limit: .max
        )
        let notifications = NotificationPlanner.plan(
            timetables: timetables(days: 2, from: now),
            preferences: preferences,
            timeZone: tz,
            now: now,
            limit: .max
        )
        let atTimeIDs = Set(notifications.filter { $0.kind == .atTime }.map(\.id))

        XCTAssertFalse(alarms.isEmpty)
        for alarm in alarms {
            XCTAssertTrue(
                atTimeIDs.contains(alarm.key),
                "no at-time notification is keyed \(alarm.key) — silencing would miss it"
            )
        }
        // And the correspondence is exact, not merely one-way: with the same inputs and no limit,
        // every at-time notification has an alarm that can take its sound over.
        XCTAssertEqual(Set(alarms.map(\.key)), atTimeIDs)
    }

    /// A pre-reminder must never be silenced by an alarm — it fires twenty minutes earlier, where
    /// nothing else is sounding.
    func testPreReminderIDsAreNeverAlarmKeys() {
        let now = instant(0)
        let preferences = NotificationPreferences(
            isEnabled: true, notifyAtTime: true, preReminderMinutes: 20
        )
        let alarmKeys = Set(
            AdhanAlarmPlanner.plan(
                timetables: timetables(days: 2, from: now),
                preferences: preferences,
                isEnabled: true,
                timeZone: tz,
                now: now,
                limit: .max
            ).map(\.key)
        )
        let preIDs = NotificationPlanner.plan(
            timetables: timetables(days: 2, from: now),
            preferences: preferences,
            timeZone: tz,
            now: now,
            limit: .max
        ).filter { $0.kind == .preReminder }.map(\.id)

        XCTAssertFalse(preIDs.isEmpty)
        XCTAssertTrue(preIDs.allSatisfy { !alarmKeys.contains($0) })
    }

    // MARK: - Alarm identity

    /// Re-planning must land on the same alarms rather than piling up duplicates, because nothing is
    /// remembered between launches to clean up with.
    func testTheSameDayAndPrayerAlwaysYieldTheSameAlarmID() {
        let first = AdhanAlarmPlanner.alarmID(for: "2026-07-20.fajr.atTime")
        let second = AdhanAlarmPlanner.alarmID(for: "2026-07-20.fajr.atTime")
        XCTAssertEqual(first, second)
    }

    func testDifferentPrayersAndDaysGetDifferentAlarmIDs() {
        let keys = [
            "2026-07-20.fajr.atTime",
            "2026-07-20.dhuhr.atTime",
            "2026-07-20.asr.atTime",
            "2026-07-20.maghrib.atTime",
            "2026-07-20.isha.atTime",
            "2026-07-21.fajr.atTime"
        ]
        let ids = Set(keys.map(AdhanAlarmPlanner.alarmID(for:)))
        XCTAssertEqual(ids.count, keys.count)
    }

    /// Not cosmetic. The bytes come out of a hash, so the version and variant nibbles have to be
    /// forced or the result is arbitrary bytes wearing a UUID's shape — and a framework entitled to
    /// reject a malformed identifier would reject every alarm, silently.
    func testTheAlarmIDIsAWellFormedVersion5UUID() {
        let id = AdhanAlarmPlanner.alarmID(for: "2026-07-20.maghrib.atTime")
        let string = id.uuidString
        // 8-4-4-4-12, with the version nibble leading group three and the variant leading group four.
        let groups = string.split(separator: "-")
        XCTAssertEqual(groups.map(\.count), [8, 4, 4, 4, 12])
        XCTAssertEqual(groups[2].first, "5", "version nibble should be 5, got \(string)")
        XCTAssertTrue(
            ["8", "9", "A", "B"].contains(String(groups[3].first!).uppercased()),
            "variant nibble should be 8..B, got \(string)"
        )
    }

    func testThePlannedAlarmsIDFollowsFromItsKey() {
        let planned = plan(from: instant(0)).first
        XCTAssertNotNil(planned)
        XCTAssertEqual(planned!.id, AdhanAlarmPlanner.alarmID(for: planned!.key))
    }

    // MARK: - The scheduler's behaviour where it does not depend on iOS 26

    /// Scheduling nothing accepts nothing — which is what makes a silencing set of `[]` the safe
    /// default. On a device below iOS 26 this is the only branch that ever runs.
    @MainActor
    func testSchedulingAnEmptyPlanAcceptsNothing() async {
        let accepted = await AdhanAlarmScheduler().replaceAll(with: [], voice: .default)
        XCTAssertTrue(accepted.isEmpty)
    }

    /// Below iOS 26 the control is hidden rather than shown and inert, so support and permission
    /// have to agree about that.
    @MainActor
    func testAnUnsupportedDeviceReportsUnsupportedRatherThanDenied() {
        let scheduler = AdhanAlarmScheduler()
        if AdhanAlarmScheduler.isSupported {
            XCTAssertNotEqual(scheduler.authorization, .unsupported)
        } else {
            XCTAssertEqual(scheduler.authorization, .unsupported)
        }
    }

    /// An unsupported device must never be handed alarms it cannot raise *and* have its notification
    /// sounds silenced on the strength of them.
    @MainActor
    func testAnUnsupportedDeviceAcceptsNoAlarms() async throws {
        try XCTSkipIf(AdhanAlarmScheduler.isSupported, "iOS 26 or later; covered on device instead")
        let accepted = await AdhanAlarmScheduler().replaceAll(
            with: plan(from: instant(0)),
            voice: .default
        )
        XCTAssertTrue(accepted.isEmpty)
    }

    // MARK: - The preference

    func testTheAlarmIsOffOnAFreshInstall() {
        // It overrides silent mode and Focus and holds the screen until stopped. Nobody should meet
        // that behaviour without having asked for it.
        XCTAssertFalse(PersistedSettings.default.fullAdhanAlarmEnabled)
    }

    func testTheAlarmPreferenceSurvivesASaveAndLoad() throws {
        var settings = PersistedSettings.default
        settings.fullAdhanAlarmEnabled = true
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
        XCTAssertTrue(decoded.fullAdhanAlarmEnabled)
    }

    /// Settings written before this feature existed must still decode, defaulting to off rather than
    /// throwing — the same forward-compatible decoding every other optional preference gets.
    func testSettingsSavedBeforeTheAlarmExistedStillDecode() throws {
        let data = try JSONEncoder().encode(PersistedSettings.default)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "fullAdhanAlarmEnabled")
        let trimmed = try JSONSerialization.data(withJSONObject: object)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: trimmed)
        XCTAssertFalse(decoded.fullAdhanAlarmEnabled)
    }

    // MARK: - The diagnostics alarm

    /// The diagnostics alarm must never be mistaken for a prayer's.
    ///
    /// `NotificationScheduler` silences an at-time notification when an alarm was accepted for the
    /// same key, and it matches on the `"<day>.<prayer>.atTime"` shape the planner builds. A test
    /// key that collided with that shape would silence a real prayer's notification, which is the
    /// one failure this feature must not be able to cause.
    func testTheDiagnosticsKeyCannotBeMistakenForAPrayers() {
        let key = AdhanAlarmScheduler.testKey
        XCTAssertFalse(key.hasSuffix(".atTime"))
        for prayer in Prayer.salah {
            XCTAssertFalse(key.contains(".\(prayer.rawValue)."))
        }
    }

    /// And its id must differ from every alarm a real plan would register, so sparing it during a
    /// reschedule cannot spare a prayer's alarm by accident.
    func testTheDiagnosticsAlarmIDCollidesWithNoPlannedAlarm() {
        let planned = plan(days: 7, from: Date(), limit: 100)
        let diagnostics = AdhanAlarmPlanner.alarmID(for: AdhanAlarmScheduler.testKey)

        XCTAssertFalse(planned.isEmpty, "no planned alarms to compare against")
        for item in planned {
            XCTAssertNotEqual(item.id, diagnostics)
        }
    }
}
