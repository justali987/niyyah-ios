import XCTest
@testable import Niyyah

/// Tests for the Live Activity's content-state mapping. The actual `Activity<T>.request`/`.update`/
/// `.end` calls in `PrayerLiveActivityController` aren't unit-tested here, matching how
/// `NotificationScheduler`'s `UNUserNotificationCenter` calls aren't either — both are thin,
/// environment-dependent I/O wrappers around a pure planning/mapping step that *is* tested directly.
final class LiveActivityContentStateTests: XCTestCase {

    func testContentStateMirrorsSnapshot() {
        let context = SharedPrayerContext(location: .placeholder)
        let engine = NiyyahEngine()
        let now = Date()
        let snapshot = engine.snapshot(now: now, context: context)

        let state = PrayerLiveActivityAttributes.ContentState.from(snapshot: snapshot, placeName: context.location.placeName)

        XCTAssertEqual(state.prayer, snapshot.next.prayer)
        XCTAssertEqual(state.targetTime, snapshot.next.time)
        XCTAssertEqual(state.periodStart, snapshot.currentStart)
        XCTAssertEqual(state.placeName, context.location.placeName)
    }

    func testContentStateCodableRoundTrip() throws {
        // ActivityKit serialises ContentState across the app/widget-extension process boundary via
        // Codable, so a lossless round trip is a real correctness requirement, not just a nicety.
        let context = SharedPrayerContext(location: .placeholder)
        let engine = NiyyahEngine()
        let snapshot = engine.snapshot(now: Date(), context: context)
        let state = PrayerLiveActivityAttributes.ContentState.from(snapshot: snapshot, placeName: context.location.placeName)

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PrayerLiveActivityAttributes.ContentState.self, from: data)
        XCTAssertEqual(state, decoded)
    }

    // MARK: - countdownRange

    /// The Dynamic Island's collapsed timer counts across this range rather than using
    /// `Text(_, style: .timer)`, because only `Text(timerInterval:)` can be told to omit hours —
    /// and the hours were the problem: the old fixed 44pt frame clipped "1:06:43" to "1:06…" for
    /// the whole first hour after every prayer.
    func testCountdownRangeSpansThePeriodToTheNextPrayer() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let target = start.addingTimeInterval(3_600)
        let state = PrayerLiveActivityAttributes.ContentState(
            prayer: .maghrib, targetTime: target, periodStart: start, placeName: "Dubai"
        )
        XCTAssertEqual(state.countdownRange.lowerBound, start)
        XCTAssertEqual(state.countdownRange.upperBound, target)
    }

    /// `ClosedRange` traps when its lower bound exceeds its upper. Without the clamp, a timetable
    /// that put `periodStart` past `targetTime` would not draw something odd — it would crash the
    /// widget extension, on the Lock Screen, where no one can see why.
    func testCountdownRangeCannotBeInverted() {
        let target = Date(timeIntervalSince1970: 1_000_000)
        let start = target.addingTimeInterval(600) // after the target: the degenerate case
        let state = PrayerLiveActivityAttributes.ContentState(
            prayer: .fajr, targetTime: target, periodStart: start, placeName: "Dubai"
        )
        XCTAssertEqual(state.countdownRange.lowerBound, target)
        XCTAssertEqual(state.countdownRange.upperBound, target)
    }
}
