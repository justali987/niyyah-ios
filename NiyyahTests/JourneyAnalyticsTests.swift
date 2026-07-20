import XCTest
@testable import Niyyah

/// Tests for the compassionate pattern analytics. All pure — build `PrayerRecord`s directly.
final class JourneyAnalyticsTests: XCTestCase {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// A fixed Monday noon reference (2026-07-20 is a Monday).
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: 12))!
    }

    private func record(_ prayer: Prayer, daysAgo: Int, status: PrayerStatus = .onTime, congregation: Bool = false) -> PrayerRecord {
        let date = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
        return PrayerRecord(
            prayer: prayer,
            status: status,
            congregation: congregation,
            atMosque: false,
            travelling: false,
            prayerDate: date,
            weekday: calendar.component(.weekday, from: date),
            dayKey: DayKey.string(for: date, timeZone: calendar.timeZone)
        )
    }

    func testSummaryCountsLoggedLateAndCongregation() {
        let records = [
            record(.fajr, daysAgo: 0),
            record(.fajr, daysAgo: 1, status: .late),
            record(.dhuhr, daysAgo: 0, congregation: true)
        ]
        let summary = JourneyAnalytics.summary(records: records, now: now, days: 7, calendar: calendar)
        XCTAssertEqual(summary.totalLogged, 3)
        XCTAssertEqual(summary.byPrayer[.fajr]?.logged, 2)
        XCTAssertEqual(summary.byPrayer[.fajr]?.late, 1)
        XCTAssertEqual(summary.congregationTotal, 1)
    }

    func testGentleStartWhenLittleData() {
        let summary = JourneyAnalytics.summary(records: [record(.fajr, daysAgo: 0)], now: now, days: 7, calendar: calendar)
        let insights = JourneyAnalytics.insights(summary: summary)
        XCTAssertEqual(insights.map(\.kind), [.gentleStart])
    }

    func testConsistentInsightForFrequentPrayer() {
        // Fajr on 6 of the last 7 days ⇒ ≥70% ⇒ "consistent".
        let records = (0..<6).map { record(.fajr, daysAgo: $0) }
        let summary = JourneyAnalytics.summary(records: records, now: now, days: 7, calendar: calendar)
        let insights = JourneyAnalytics.insights(summary: summary)
        XCTAssertTrue(insights.contains { $0.kind == .consistent(.fajr) })
    }

    func testOftenLateInsight() {
        // Asr logged 4 times, 3 late ⇒ ≥50% late ⇒ gentle "often late".
        let records = [
            record(.asr, daysAgo: 0, status: .late),
            record(.asr, daysAgo: 1, status: .late),
            record(.asr, daysAgo: 2, status: .late),
            record(.asr, daysAgo: 3, status: .onTime)
        ]
        let summary = JourneyAnalytics.summary(records: records, now: now, days: 7, calendar: calendar)
        let insights = JourneyAnalytics.insights(summary: summary)
        XCTAssertTrue(insights.contains { $0.kind == .oftenLate(.asr) })
        XCTAssertEqual(insights.first { $0.kind == .oftenLate(.asr) }?.tone, .gentle)
    }

    func testWeekendStrongerFajr() {
        // Log Fajr only on weekend days across 28 days ⇒ weekend rate clearly exceeds weekday rate.
        var records: [PrayerRecord] = []
        for offset in 0..<28 {
            let date = calendar.date(byAdding: .day, value: -offset, to: now)!
            if JourneyAnalytics.isWeekend(calendar.component(.weekday, from: date)) {
                records.append(record(.fajr, daysAgo: offset))
            }
        }
        let summary = JourneyAnalytics.summary(records: records, now: now, days: 28, calendar: calendar)
        let insights = JourneyAnalytics.insights(summary: summary)
        XCTAssertTrue(insights.contains { $0.kind == .weekendStronger(.fajr) })
    }

    func testDayGridShapeAndContents() {
        let records = [record(.fajr, daysAgo: 0), record(.dhuhr, daysAgo: 0)]
        let grid = JourneyAnalytics.dayGrid(records: records, now: now, days: 7, calendar: calendar)
        XCTAssertEqual(grid.count, 7)
        XCTAssertEqual(grid.last?.logged, [.fajr, .dhuhr])
        XCTAssertEqual(grid.first?.logged, [])
    }
}
