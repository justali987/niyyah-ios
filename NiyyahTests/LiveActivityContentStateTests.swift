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
}
