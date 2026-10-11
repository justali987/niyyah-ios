import XCTest
@testable import Niyyah

/// Tests for what Prayer Assistant *makes of* Rahmah's prayer data — not for the data itself. The
/// astronomy is `PrayerEngineTests`' job and is not repeated here.
///
/// The thing being pinned is the rule that matters most in this feature: Prayer Assistant reads the
/// engine's answer and never forms its own. Every assertion below compares the summary against the
/// snapshot it was built from, at the instants where a second implementation would most easily drift
/// — the moment a prayer turns over, and the hours after Isha when "next" belongs to tomorrow.
final class PrayerAssistantSummaryTests: XCTestCase {

    private let engine = NiyyahEngine()
    private let context = SharedPrayerContext(location: .placeholder)   // Dubai
    private var zone: TimeZone { TimeZone(identifier: "Asia/Dubai")! }

    private func instant(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        var c = DateComponents()
        (c.year, c.month, c.day, c.hour, c.minute) = (y, m, d, h, min)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        return cal.date(from: c)!
    }

    private func summary(at date: Date) -> PrayerAssistantSummary {
        PrayerAssistantSummary(snapshot: engine.snapshot(now: date, context: context))
    }

    // MARK: - It reports the engine, and only the engine

    func testMiddayContextMatchesTheEngineExactly() {
        let now = instant(2026, 7, 20, 13, 30)
        let snapshot = engine.snapshot(now: now, context: context)
        let summary = PrayerAssistantSummary(snapshot: snapshot)

        XCTAssertEqual(summary.current, snapshot.current)
        XCTAssertEqual(summary.next, snapshot.next)
        XCTAssertEqual(summary.timeUntilNext, snapshot.timeUntilNext, accuracy: 0.001)
        XCTAssertGreaterThan(summary.next.time, now, "the next marker must be ahead of now")
    }

    func testTheSummaryNeverInventsACurrentPrayer() {
        // Whatever the engine says about `current`, including nil, passes through untouched. Prayer
        // Assistant showing a prayer the app does not claim is the exact failure this guards.
        for hour in [0, 3, 5, 9, 13, 17, 20, 23] {
            let now = instant(2026, 7, 20, hour, 15)
            let snapshot = engine.snapshot(now: now, context: context)
            XCTAssertEqual(PrayerAssistantSummary(snapshot: snapshot).current, snapshot.current)
        }
    }

    // MARK: - The boundary

    func testTheOldPrayerIsNotStillShownOnceTheNextOneStarts() {
        // A minute either side of a real marker. The app must not keep naming the prayer that just
        // ended, and it must not skip ahead before the engine has.
        let maghrib = engine.timetable(for: instant(2026, 7, 20, 12, 0), context: context).maghrib

        let before = summary(at: maghrib.addingTimeInterval(-60))
        let after = summary(at: maghrib.addingTimeInterval(60))

        XCTAssertEqual(before.next.prayer, .maghrib, "a minute before Maghrib it is still what's next")
        XCTAssertEqual(after.current?.prayer, .maghrib, "a minute after, Maghrib is the current period")
        XCTAssertNotEqual(after.next.prayer, .maghrib, "and it is no longer what's next")
    }

    func testCountdownIsNeverNegativeAtTheBoundary() {
        let maghrib = engine.timetable(for: instant(2026, 7, 20, 12, 0), context: context).maghrib
        for offset in [-1.0, 0.0, 1.0, 30.0] {
            XCTAssertGreaterThanOrEqual(summary(at: maghrib.addingTimeInterval(offset)).timeUntilNext, 0)
        }
    }

    // MARK: - Across midnight

    func testAfterIshaTheNextMarkerIsTomorrowAndIsLabelledSo() {
        // The case a naive implementation gets wrong by running out of markers at the end of the day
        // and showing nothing, or by comparing clock times and deciding 4am is "earlier" than 9pm.
        let lateEvening = instant(2026, 7, 20, 23, 30)
        let s = summary(at: lateEvening)

        XCTAssertGreaterThan(s.next.time, lateEvening)
        XCTAssertTrue(s.nextIsTomorrow, "after Isha, the next marker belongs to the following day")
        XCTAssertEqual(s.next.prayer, .fajr)
    }

    func testJustAfterMidnightStillPointsAtTheComingFajr() {
        let afterMidnight = instant(2026, 7, 21, 0, 45)
        let s = summary(at: afterMidnight)
        XCTAssertEqual(s.next.prayer, .fajr)
        XCTAssertGreaterThan(s.next.time, afterMidnight)
        XCTAssertLessThan(s.timeUntilNext, 6 * 3600, "Fajr is hours away, not a day away")
    }

    func testDaytimeNextIsNotLabelledTomorrow() {
        XCTAssertFalse(summary(at: instant(2026, 7, 20, 13, 30)).nextIsTomorrow)
    }
}
