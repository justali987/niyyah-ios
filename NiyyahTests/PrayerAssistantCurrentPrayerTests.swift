import XCTest
@testable import Niyyah

/// Regression tests for the marker that is not a prayer.
///
/// On a real device at 11:08 on Friday 2 October 2026, Prayer Assistant announced "Sunrise · 6:08 AM"
/// as the user's current prayer, above "Next: Jumu'ah · 12:11 PM". Sunrise is a boundary, not a
/// salah — `Prayer.isSalah` has said so since the engine was written — and between sunrise and Dhuhr
/// there is simply no prayer in progress.
///
/// Everything here runs against Rahmah's real prayer engine. No fixture decides what counts as a
/// prayer, and no second calculation exists: the test is `isSalah`, from the existing model.
final class PrayerAssistantCurrentPrayerTests: XCTestCase {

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

    // MARK: - The reported bug

    func testSunriseIsNeverPresentedAsTheCurrentPrayer() {
        // The exact moment from the device: Friday 2 October 2026, 11:08 in Dubai.
        let now = instant(2026, 10, 2, 11, 8)
        let summary = summary(at: now)

        // The engine still reports Sunrise as the most recent marker — that is correct and unchanged.
        XCTAssertEqual(summary.current?.prayer, .sunrise, "the marker itself is still reported")
        XCTAssertFalse(summary.current!.prayer.isSalah)

        // What the screen may show as the current prayer is nil, because there is no prayer in
        // progress between sunrise and Dhuhr.
        XCTAssertNil(summary.currentSalah, "Sunrise must never surface as the current prayer")
    }

    func testTheNextMarkerIsStillReportedDuringThatWindow() {
        // Suppressing the heading must not cost the user the thing that matters: what is coming.
        let summary = summary(at: instant(2026, 10, 2, 11, 8))
        XCTAssertEqual(summary.next.prayer, .dhuhr)
        XCTAssertGreaterThan(summary.timeUntilNext, 0)
        XCTAssertFalse(summary.nextIsTomorrow)
    }

    func testSunriseIsStillAvailableAsAMarkerInItsOwnRight() {
        // Before sunrise, Sunrise is the *next* marker and must still be reported as one. The fix
        // concerns what may be called the current prayer, not whether Sunrise exists.
        let summary = summary(at: instant(2026, 10, 2, 5, 55))
        XCTAssertEqual(summary.next.prayer, .sunrise)
        XCTAssertEqual(summary.currentSalah?.prayer, .fajr, "Fajr is genuinely in progress here")
    }

    // MARK: - Every other state still works

    func testOrdinarySalahPeriodsAreUnaffected() {
        // Across a whole day, `currentSalah` equals `current` for every marker that is a prayer, and
        // is nil only where the engine itself says the marker is not one.
        for hour in 0...23 {
            let summary = summary(at: instant(2026, 10, 2, hour, 30))
            if let current = summary.current, current.prayer.isSalah {
                XCTAssertEqual(summary.currentSalah, current, "hour \(hour)")
            } else {
                XCTAssertNil(summary.currentSalah, "hour \(hour)")
            }
        }
    }

    func testAtLeastOneHourOfTheDayIsGenuinelySuppressed() {
        // Guards the test above from passing vacuously: the sunrise window must actually occur.
        let suppressed = (0...23).filter { summary(at: instant(2026, 10, 2, $0, 30)).currentSalah == nil }
        XCTAssertFalse(suppressed.isEmpty, "the sunrise-to-Dhuhr window must exist in a real day")
        for hour in suppressed {
            XCTAssertEqual(summary(at: instant(2026, 10, 2, hour, 30)).current?.prayer, .sunrise,
                           "the only thing ever suppressed is Sunrise")
        }
    }

    func testAfterIshaTheCurrentPrayerIsStillIshaAndNextIsTomorrowsFajr() {
        let summary = summary(at: instant(2026, 10, 2, 22, 30))
        XCTAssertEqual(summary.currentSalah?.prayer, .isha, "Isha is a salah and stays on screen")
        XCTAssertEqual(summary.next.prayer, .fajr)
        XCTAssertTrue(summary.nextIsTomorrow, "the day-offset reasoning is unchanged")
    }

    func testJumuahIsHandledLikeAnyOtherDhuhr() {
        // 2 October 2026 is a Friday. Jumu'ah is Dhuhr — a salah — so once it has begun it is the
        // current prayer exactly as Dhuhr would be on any other day.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let friday = instant(2026, 10, 2, 13, 0)
        XCTAssertEqual(calendar.component(.weekday, from: friday), 6, "2026-10-02 is a Friday")

        let summary = summary(at: friday)
        XCTAssertEqual(summary.currentSalah?.prayer, .dhuhr)
        XCTAssertTrue(summary.currentSalah!.prayer.isSalah)
    }

    // MARK: - The opportunity engine

    func testTheOpportunityEngineDoesNotReadTheCurrentMarkerAtAll() {
        // Sunrise cannot become an "active prayer" input because there is no such input: the engine
        // reads `next`, `nextIsTomorrow` and `timeUntilNext`, and nothing else. Proven by holding
        // those three fixed and varying `current` between Sunrise and a real salah — the outcome must
        // be identical, which it could not be if `current` influenced anything.
        let now = Date(timeIntervalSince1970: 1_750_000_000)
        let next = PrayerMoment(prayer: .dhuhr, time: now.addingTimeInterval(1_800), dayOffset: 0)

        func outcome(current: PrayerMoment?) -> PrayerOpportunity {
            let summary = PrayerAssistantSummary(
                snapshot: TimelineSnapshot(
                    now: now,
                    current: current,
                    next: next,
                    currentStart: current?.time ?? now,
                    progress: 0.5
                )
            )
            let space = PrayerSpace(
                id: "a", name: "Masjid Aysha", kind: .mosque,
                coordinates: Coordinates(latitude: 25.1972, longitude: 55.2744),
                straightLineDistanceMeters: 400, source: .openStreetMap
            )
            return PrayerOpportunityEngine.assess(
                PrayerOpportunityInput(
                    now: now,
                    prayer: summary,
                    candidates: [space],
                    routes: ["a": PrayerSpaceRoute(prayerSpaceID: "a",
                                                   walkingDuration: 7 * 60,
                                                   routeDistanceMeters: 500)]
                )
            )
        }

        let afterSunrise = outcome(
            current: PrayerMoment(prayer: .sunrise, time: now.addingTimeInterval(-18_000), dayOffset: 0)
        )
        let duringFajr = outcome(
            current: PrayerMoment(prayer: .fajr, time: now.addingTimeInterval(-18_000), dayOffset: 0)
        )
        let noCurrentAtAll = outcome(current: nil)

        XCTAssertEqual(afterSunrise, duringFajr, "the current marker is not an engine input")
        XCTAssertEqual(afterSunrise, noCurrentAtAll)
        XCTAssertEqual(afterSunrise.facts?.context.nextMarker.prayer, .dhuhr,
                       "the deadline is the next marker, never the current one")
    }

    func testTheOpportunityDeadlineInTheSunriseWindowIsTheNextPrayer() {
        // End to end with the real engine at the reported moment: whatever the opportunity says, it
        // is measured against Dhuhr, not against Sunrise.
        let now = instant(2026, 10, 2, 11, 8)
        let summary = summary(at: now)
        let space = PrayerSpace(
            id: "a", name: "Masjid Aysha", kind: .mosque,
            coordinates: Coordinates(latitude: 25.1972, longitude: 55.2744),
            straightLineDistanceMeters: 400, source: .openStreetMap
        )
        let result = PrayerOpportunityEngine.assess(
            PrayerOpportunityInput(
                now: now,
                prayer: summary,
                candidates: [space],
                routes: ["a": PrayerSpaceRoute(prayerSpaceID: "a",
                                               walkingDuration: 7 * 60,
                                               routeDistanceMeters: 500)]
            )
        )
        XCTAssertEqual(result.facts?.context.nextMarker.prayer, .dhuhr)
        XCTAssertNotEqual(result.facts?.context.nextMarker.prayer, .sunrise)
    }
}
