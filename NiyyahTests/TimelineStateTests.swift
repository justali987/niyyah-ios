import XCTest
@testable import Niyyah

/// Tests for `PrayerTimeline.snapshot` — the "where are we in the day" logic the hero and widgets
/// depend on. Uses the real engine to build three consecutive days, then probes specific instants.
final class TimelineStateTests: XCTestCase {

    private let engine = NiyyahEngine()
    private let context = SharedPrayerContext(location: .placeholder)
    private var tz: TimeZone { context.location.timeZone }

    private func instant(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func snapshot(at now: Date) -> TimelineSnapshot {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let yesterday = engine.timetable(for: calendar.date(byAdding: .day, value: -1, to: now)!, context: context)
        let today = engine.timetable(for: now, context: context)
        let tomorrow = engine.timetable(for: calendar.date(byAdding: .day, value: 1, to: now)!, context: context)
        return PrayerTimeline.snapshot(now: now, yesterday: yesterday, today: today, tomorrow: tomorrow)
    }

    func testNextIsAlwaysInTheFuture() {
        for hour in [0, 5, 9, 13, 17, 20, 23] {
            let now = instant(2026, 7, 20, hour)
            XCTAssertGreaterThan(snapshot(at: now).next.time, now, "hour \(hour)")
        }
    }

    func testMiddayFallsBetweenDhuhrAndAsr() {
        let today = engine.timetable(for: instant(2026, 7, 20, 12), context: context)
        // Pick an instant a minute after Dhuhr.
        let now = today.dhuhr.addingTimeInterval(60)
        let snap = snapshot(at: now)
        XCTAssertEqual(snap.current?.prayer, .dhuhr)
        XCTAssertEqual(snap.next.prayer, .asr)
    }

    func testBeforeFajrCurrentIsYesterdaysIsha() {
        // 3am is before Fajr; the active period is the previous day's Isha.
        let now = instant(2026, 7, 20, 3)
        let snap = snapshot(at: now)
        XCTAssertEqual(snap.next.prayer, .fajr)
        XCTAssertEqual(snap.next.dayOffset, 0)
        XCTAssertEqual(snap.current?.prayer, .isha)
        XCTAssertEqual(snap.current?.dayOffset, -1)
    }

    func testAfterIshaNextIsTomorrowsFajr() {
        let today = engine.timetable(for: instant(2026, 7, 20, 12), context: context)
        let now = today.isha.addingTimeInterval(60)
        let snap = snapshot(at: now)
        XCTAssertEqual(snap.next.prayer, .fajr)
        XCTAssertEqual(snap.next.dayOffset, 1)
    }

    func testProgressStaysWithinUnitInterval() {
        for hour in stride(from: 0, to: 24, by: 2) {
            let snap = snapshot(at: instant(2026, 7, 20, hour))
            XCTAssertGreaterThanOrEqual(snap.progress, 0)
            XCTAssertLessThanOrEqual(snap.progress, 1)
        }
    }
}
