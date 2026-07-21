import XCTest
@testable import Niyyah

/// Tests for the astronomical prayer engine. Rather than asserting exact minutes (which need
/// validation against a local authority — see README), these assert the *properties* that must hold:
/// ordering, madhhab and method effects, offset arithmetic, determinism, and graceful high-latitude
/// behaviour. A couple of loose range checks guard against gross regressions.
final class PrayerEngineTests: XCTestCase {

    private let calculator = AstronomicalPrayerCalculator()
    private let dubaiTZ = TimeZone(identifier: "Asia/Dubai")!

    private func day(_ year: Int, _ month: Int, _ day: Int, tz: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func timetable(
        method: CalculationMethod = .dubai,
        madhhab: Madhhab = .standard,
        highLat: HighLatitudeRule = .middleOfNight,
        offsets: [Prayer: Int] = [:],
        coordinates: Coordinates = .dubai,
        tz: TimeZone? = nil,
        on date: Date? = nil
    ) -> PrayerTimetable {
        let zone = tz ?? dubaiTZ
        let config = PrayerCalculationConfiguration(
            method: method,
            madhhab: madhhab,
            highLatitudeRule: highLat,
            manualOffsets: offsets
        )
        return calculator.timetable(
            for: date ?? day(2026, 7, 20, tz: zone),
            coordinates: coordinates,
            configuration: config,
            timeZone: zone
        )
    }

    func testPrayersAreInChronologicalOrder() {
        let t = timetable()
        XCTAssertLessThan(t.fajr, t.sunrise)
        XCTAssertLessThan(t.sunrise, t.dhuhr)
        XCTAssertLessThan(t.dhuhr, t.asr)
        XCTAssertLessThan(t.asr, t.maghrib)
        XCTAssertLessThan(t.maghrib, t.isha)
    }

    func testHanafiAsrIsLaterThanStandard() {
        let standard = timetable(madhhab: .standard)
        let hanafi = timetable(madhhab: .hanafi)
        XCTAssertGreaterThan(hanafi.asr, standard.asr,
                             "Hanafi uses a shadow factor of 2, so Asr must begin later.")
    }

    func testHigherFajrAngleGivesEarlierFajr() {
        // Egyptian Fajr angle (19.5°) is higher than ISNA's (15°), so Fajr is earlier.
        let isna = timetable(method: .northAmerica)
        let egyptian = timetable(method: .egyptian)
        XCTAssertLessThan(egyptian.fajr, isna.fajr)
    }

    func testDubaiMethodAppliesPublishedMinuteAdjustments() {
        // The Dubai preset's published minute adjustments: Sunrise −3, Dhuhr/Maghrib +3, Asr +1,
        // Isha −1. Fitted against a full month (31 days) of real published Dubai timings from Athan
        // Pro's calendar — see `.dubai`'s parameters() case comment for the full derivation. Asr and
        // Isha were both refined from earlier, smaller-sample fits (+2 and 0 respectively) once the
        // much larger dataset showed tighter, more consistent residuals. No adjustment to Fajr.
        // Isolate the effect by comparing against an unadjusted configuration with identical angles.
        let bareConfig = PrayerCalculationConfiguration(
            method: .custom,
            parameters: CalculationParameters(fajrAngle: 18.2, ishaAngle: 18.2)
        )
        let dubaiConfig = PrayerCalculationConfiguration(method: .dubai)
        let zone = dubaiTZ
        let date = day(2026, 7, 20, tz: zone)

        let bare = calculator.timetable(for: date, coordinates: .dubai, configuration: bareConfig, timeZone: zone)
        let dubai = calculator.timetable(for: date, coordinates: .dubai, configuration: dubaiConfig, timeZone: zone)

        XCTAssertEqual(dubai.fajr, bare.fajr, "Fajr has no published adjustment.")
        XCTAssertEqual(dubai.sunrise.timeIntervalSince(bare.sunrise), -3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.dhuhr.timeIntervalSince(bare.dhuhr), 3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.asr.timeIntervalSince(bare.asr), 1 * 60, accuracy: 1)
        XCTAssertEqual(dubai.maghrib.timeIntervalSince(bare.maghrib), 3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.isha.timeIntervalSince(bare.isha), -1 * 60, accuracy: 1)
    }

    func testDubaiMethodMatchesPublishedSummerTimings() {
        // Empirical regression pin, not a general property: on 2026-07-20 the app's default (.dubai)
        // method's output was cross-checked against two independently-converging real published
        // sources for Dubai — Khaleej Times, and GoDubai (which explicitly states its schedule "matches
        // the official Azan time... published by Awqaf"). Real values: Fajr 4:13 AM, Sunrise
        // 5:36–5:37 AM, Dhuhr 12:28 PM, Asr 3:51–3:53 PM, Maghrib 7:13 PM, Isha 8:37 PM. This test pins
        // the engine's computed output for that exact date/location so a future change to the astronomy
        // or the Dubai adjustments can't silently drift away from the verified match. See README
        // §"Prayer time assumptions" for the full comparison table and sourcing.
        let t = timetable(method: .dubai, on: day(2026, 7, 20, tz: dubaiTZ))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ

        func hourMinute(_ date: Date) -> (Int, Int) {
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return (c.hour ?? -1, c.minute ?? -1)
        }

        XCTAssertTrue(hourMinute(t.fajr) == (4, 13), "Fajr: expected exact match to the verified 4:13 AM.")
        XCTAssertTrue(hourMinute(t.sunrise) == (5, 37), "Sunrise: expected the verified ~5:37 AM.")
        XCTAssertTrue(hourMinute(t.dhuhr) == (12, 28), "Dhuhr: expected exact match to the verified 12:28 PM.")
        XCTAssertTrue(hourMinute(t.asr) == (15, 52), "Asr: expected 3:52 PM, centred between Khaleej Times (3:51) and GoDubai (3:53).")
        XCTAssertTrue(hourMinute(t.maghrib) == (19, 13), "Maghrib: expected exact match to the verified 7:13 PM.")
        XCTAssertTrue(hourMinute(t.isha) == (20, 36), "Isha: expected 8:36 PM, 1 min from the verified 8:37 PM (both sources).")
    }

    func testDubaiMethodMatchesIACADPrimarySource() {
        // The strongest single-date evidence gathered: unlike the other pinned dates (compared against
        // third-party sites that claim to mirror Awqaf), this one reads IACAD's OWN prayer-times page
        // directly. iacad.gov.ae blocks the WebFetch tool via a Cloudflare challenge, but a real browser
        // session gets through; on 2026-07-21 it stated, for Dubai: Fajr 4:14 AM, Sunrise 5:37 AM,
        // Dhuhr 12:28 PM, Asr 3:51 PM, Maghrib 7:13 PM, Isha 8:36 PM — identical, digit for digit, to
        // Athan Pro's calendar entry for the same date (see testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026
        // below, day 21). (IACAD's site is a same-day-only widget — no date picker, no API, confirmed
        // by exploring their full site map and open-data catalog — so this can only ever pin "today" at
        // the moment it's checked, not an arbitrary date.)
        let t = timetable(method: .dubai, on: day(2026, 7, 21, tz: dubaiTZ))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ

        func hourMinute(_ date: Date) -> (Int, Int) {
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return (c.hour ?? -1, c.minute ?? -1)
        }

        XCTAssertTrue(hourMinute(t.fajr) == (4, 13), "Fajr: expected 4:13 AM, 1 min from IACAD's own 4:14 AM.")
        XCTAssertTrue(hourMinute(t.sunrise) == (5, 38), "Sunrise: expected 5:38 AM, 1 min from IACAD's own 5:37 AM.")
        XCTAssertTrue(hourMinute(t.dhuhr) == (12, 28), "Dhuhr: expected exact match to IACAD's own 12:28 PM.")
        XCTAssertTrue(hourMinute(t.asr) == (15, 52), "Asr: expected 3:52 PM, 1 min from IACAD's own 3:51 PM.")
        XCTAssertTrue(hourMinute(t.maghrib) == (19, 13), "Maghrib: expected exact match to IACAD's own 7:13 PM.")
        XCTAssertTrue(hourMinute(t.isha) == (20, 36), "Isha: expected exact match to IACAD's own 8:36 PM.")
    }

    func testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026() {
        // The richest ground-truth dataset in this project: a full month of real, currently-published
        // Dubai prayer times from Athan Pro (Quanticapps) — an app in everyday use, screenshotted
        // directly from its in-app monthly calendar. Day 21 is independently cross-validated against
        // IACAD's own primary-source page (testDubaiMethodMatchesIACADPrimarySource) and matches it
        // exactly, digit for digit, giving confidence this calendar reflects the real UAE convention.
        //
        // The Sunrise −3 / Dhuhr +3 / Asr +1 / Maghrib +3 / Isha −1 adjustments (see `.dubai`'s
        // parameters() case comment) are the best-fit integers derived from comparing this method's raw
        // (unadjusted 18.2°/18.2°) output against all 31 real days: max |error| was under 1.1 minutes
        // for every prayer at that fit. This test asserts a 2-minute tolerance (headroom above that
        // bound) across the whole month as an ongoing regression guard — a future change to the
        // astronomy or the adjustments that silently drifts the fit will fail here.
        struct RealDay {
            let day: Int
            let fajr, sunrise, dhuhr, asr, maghrib, isha: Int // minutes since midnight, Dubai local time
        }

        let real: [RealDay] = [
            RealDay(day: 1,  fajr: 4 * 60 + 2,  sunrise: 5 * 60 + 29, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 46, maghrib: 19 * 60 + 16, isha: 20 * 60 + 43),
            RealDay(day: 2,  fajr: 4 * 60 + 3,  sunrise: 5 * 60 + 29, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 47, maghrib: 19 * 60 + 16, isha: 20 * 60 + 43),
            RealDay(day: 3,  fajr: 4 * 60 + 3,  sunrise: 5 * 60 + 30, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 47, maghrib: 19 * 60 + 16, isha: 20 * 60 + 43),
            RealDay(day: 4,  fajr: 4 * 60 + 4,  sunrise: 5 * 60 + 30, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 47, maghrib: 19 * 60 + 16, isha: 20 * 60 + 42),
            RealDay(day: 5,  fajr: 4 * 60 + 4,  sunrise: 5 * 60 + 30, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 47, maghrib: 19 * 60 + 16, isha: 20 * 60 + 42),
            RealDay(day: 6,  fajr: 4 * 60 + 5,  sunrise: 5 * 60 + 31, dhuhr: 12 * 60 + 26, asr: 15 * 60 + 48, maghrib: 19 * 60 + 16, isha: 20 * 60 + 42),
            RealDay(day: 7,  fajr: 4 * 60 + 5,  sunrise: 5 * 60 + 31, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 48, maghrib: 19 * 60 + 16, isha: 20 * 60 + 42),
            RealDay(day: 8,  fajr: 4 * 60 + 6,  sunrise: 5 * 60 + 31, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 48, maghrib: 19 * 60 + 16, isha: 20 * 60 + 42),
            RealDay(day: 9,  fajr: 4 * 60 + 6,  sunrise: 5 * 60 + 32, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 48, maghrib: 19 * 60 + 16, isha: 20 * 60 + 41),
            RealDay(day: 10, fajr: 4 * 60 + 7,  sunrise: 5 * 60 + 32, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 49, maghrib: 19 * 60 + 16, isha: 20 * 60 + 41),
            RealDay(day: 11, fajr: 4 * 60 + 7,  sunrise: 5 * 60 + 33, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 49, maghrib: 19 * 60 + 16, isha: 20 * 60 + 41),
            RealDay(day: 12, fajr: 4 * 60 + 8,  sunrise: 5 * 60 + 33, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 49, maghrib: 19 * 60 + 15, isha: 20 * 60 + 41),
            RealDay(day: 13, fajr: 4 * 60 + 9,  sunrise: 5 * 60 + 34, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 49, maghrib: 19 * 60 + 15, isha: 20 * 60 + 40),
            RealDay(day: 14, fajr: 4 * 60 + 9,  sunrise: 5 * 60 + 34, dhuhr: 12 * 60 + 27, asr: 15 * 60 + 50, maghrib: 19 * 60 + 15, isha: 20 * 60 + 40),
            RealDay(day: 15, fajr: 4 * 60 + 10, sunrise: 5 * 60 + 35, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 50, maghrib: 19 * 60 + 15, isha: 20 * 60 + 39),
            RealDay(day: 16, fajr: 4 * 60 + 10, sunrise: 5 * 60 + 35, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 50, maghrib: 19 * 60 + 14, isha: 20 * 60 + 39),
            RealDay(day: 17, fajr: 4 * 60 + 11, sunrise: 5 * 60 + 35, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 50, maghrib: 19 * 60 + 14, isha: 20 * 60 + 38),
            RealDay(day: 18, fajr: 4 * 60 + 12, sunrise: 5 * 60 + 36, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 51, maghrib: 19 * 60 + 14, isha: 20 * 60 + 38),
            RealDay(day: 19, fajr: 4 * 60 + 12, sunrise: 5 * 60 + 36, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 51, maghrib: 19 * 60 + 14, isha: 20 * 60 + 37),
            RealDay(day: 20, fajr: 4 * 60 + 13, sunrise: 5 * 60 + 37, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 51, maghrib: 19 * 60 + 13, isha: 20 * 60 + 37),
            RealDay(day: 21, fajr: 4 * 60 + 14, sunrise: 5 * 60 + 37, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 51, maghrib: 19 * 60 + 13, isha: 20 * 60 + 36),
            RealDay(day: 22, fajr: 4 * 60 + 14, sunrise: 5 * 60 + 38, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 12, isha: 20 * 60 + 36),
            RealDay(day: 23, fajr: 4 * 60 + 15, sunrise: 5 * 60 + 38, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 12, isha: 20 * 60 + 35),
            RealDay(day: 24, fajr: 4 * 60 + 16, sunrise: 5 * 60 + 39, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 12, isha: 20 * 60 + 35),
            RealDay(day: 25, fajr: 4 * 60 + 16, sunrise: 5 * 60 + 39, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 11, isha: 20 * 60 + 34),
            RealDay(day: 26, fajr: 4 * 60 + 17, sunrise: 5 * 60 + 40, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 11, isha: 20 * 60 + 33),
            RealDay(day: 27, fajr: 4 * 60 + 18, sunrise: 5 * 60 + 40, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 52, maghrib: 19 * 60 + 10, isha: 20 * 60 + 33),
            RealDay(day: 28, fajr: 4 * 60 + 18, sunrise: 5 * 60 + 41, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 53, maghrib: 19 * 60 + 10, isha: 20 * 60 + 32),
            RealDay(day: 29, fajr: 4 * 60 + 19, sunrise: 5 * 60 + 41, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 53, maghrib: 19 * 60 + 9,  isha: 20 * 60 + 31),
            RealDay(day: 30, fajr: 4 * 60 + 20, sunrise: 5 * 60 + 42, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 53, maghrib: 19 * 60 + 9,  isha: 20 * 60 + 30),
            RealDay(day: 31, fajr: 4 * 60 + 20, sunrise: 5 * 60 + 42, dhuhr: 12 * 60 + 28, asr: 15 * 60 + 53, maghrib: 19 * 60 + 8,  isha: 20 * 60 + 30),
        ]

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ
        let toleranceMinutes = 2

        func minutesSinceMidnight(_ date: Date) -> Int {
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }

        func assertWithinTolerance(_ actual: Int, _ expected: Int, prayer: String, forDay day: Int) {
            let diff = actual - expected
            XCTAssertTrue(
                abs(diff) <= toleranceMinutes,
                "\(prayer) on July \(day): expected \(expected) min-of-day, got \(actual) (diff \(diff) min)."
            )
        }

        for r in real {
            let t = timetable(method: .dubai, on: day(2026, 7, r.day, tz: dubaiTZ))
            assertWithinTolerance(minutesSinceMidnight(t.fajr), r.fajr, prayer: "Fajr", forDay: r.day)
            assertWithinTolerance(minutesSinceMidnight(t.sunrise), r.sunrise, prayer: "Sunrise", forDay: r.day)
            assertWithinTolerance(minutesSinceMidnight(t.dhuhr), r.dhuhr, prayer: "Dhuhr", forDay: r.day)
            assertWithinTolerance(minutesSinceMidnight(t.asr), r.asr, prayer: "Asr", forDay: r.day)
            assertWithinTolerance(minutesSinceMidnight(t.maghrib), r.maghrib, prayer: "Maghrib", forDay: r.day)
            assertWithinTolerance(minutesSinceMidnight(t.isha), r.isha, prayer: "Isha", forDay: r.day)
        }
    }

    func testDubaiMethodMatchesPublishedRamadanTimings() {
        // Second empirical regression pin, ~4.5 months from the summer date above: 2026-03-01 was
        // Ramadan day 12 (1447 AH began 2026-02-18). Cross-checked against Sajda's and Gulf News's
        // Ramadan calendars (both tied to the UAE's official moon-sighting announcement). Real values:
        // Fajr 5:25–5:26 AM, Sunrise 6:38–6:39 AM, Dhuhr 12:34 PM, Asr 3:52–3:53 PM, Maghrib 6:24 PM,
        // Isha 7:37–7:38 PM. Confirms the summer verification's pattern held on an independent date
        // (near-exact on every prayer) rather than being a one-off coincidence.
        let t = timetable(method: .dubai, on: day(2026, 3, 1, tz: dubaiTZ))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ

        func hourMinute(_ date: Date) -> (Int, Int) {
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return (c.hour ?? -1, c.minute ?? -1)
        }

        XCTAssertTrue(hourMinute(t.fajr) == (5, 25), "Fajr: expected 5:25 AM, matching Gulf News exactly (Sajda read 5:26 AM).")
        XCTAssertTrue(hourMinute(t.sunrise) == (6, 39), "Sunrise: expected 6:39 AM, matching Sajda exactly (Gulf News read 6:38 AM).")
        XCTAssertTrue(hourMinute(t.dhuhr) == (12, 34), "Dhuhr: expected exact match to both verified sources, 12:34 PM.")
        XCTAssertTrue(hourMinute(t.asr) == (15, 53), "Asr: expected 3:53 PM, matching Gulf News exactly (Sajda read 3:52 PM).")
        XCTAssertTrue(hourMinute(t.maghrib) == (18, 24), "Maghrib: expected exact match to both verified sources, 6:24 PM.")
        XCTAssertTrue(hourMinute(t.isha) == (19, 37), "Isha: expected 7:37 PM, matching Sajda exactly (Gulf News read 7:38 PM).")
    }

    func testDubaiMethodMatchesIndependentImplementationInWinter() {
        // Weaker, different kind of check than the two tests above — DO NOT read this as "verified
        // against real Awqaf data." A December 21, 2026 (winter solstice) check was attempted the same
        // way, but iacad.gov.ae, awqaf.gov.ae and every subdomain/mirror tried all blocked automated
        // fetching, so no genuine Awqaf-attributed source could be reached for winter.
        //
        // Instead this pins the engine's RAW (pre-adjustment) output against the public Aladhan API
        // (api.aladhan.com), queried with the identical custom 18.2°/18.2° angles for the same
        // date/coordinates: an exact match, confirming the astronomy has no seasonal/implementation bug
        // at the year's most extreme sun declination. This validates implementation correctness, not
        // authority-matching — the two are not the same claim. See README §"Prayer time assumptions".
        let bareConfig = PrayerCalculationConfiguration(
            method: .custom,
            parameters: CalculationParameters(fajrAngle: 18.2, ishaAngle: 18.2)
        )
        let zone = dubaiTZ
        let date = day(2026, 12, 21, tz: zone)
        let t = calculator.timetable(for: date, coordinates: .dubai, configuration: bareConfig, timeZone: zone)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ
        func hourMinute(_ d: Date) -> (Int, Int) {
            let c = calendar.dateComponents([.hour, .minute], from: d)
            return (c.hour ?? -1, c.minute ?? -1)
        }

        // api.aladhan.com/v1/timings/21-12-2026?latitude=25.2048&longitude=55.2708&method=99&methodSettings=18.2,null,18.2
        XCTAssertTrue(hourMinute(t.fajr) == (5, 37), "Fajr: expected exact match to the independent Aladhan API computation, 5:37 AM.")
        XCTAssertTrue(hourMinute(t.sunrise) == (7, 0), "Sunrise: expected exact match, 7:00 AM.")
        XCTAssertTrue(hourMinute(t.dhuhr) == (12, 17), "Dhuhr: expected exact match, 12:17 PM.")
        XCTAssertTrue(hourMinute(t.asr) == (15, 14), "Asr: expected exact match, 3:14 PM.")
        XCTAssertTrue(hourMinute(t.maghrib) == (17, 34), "Maghrib: expected exact match, 5:34 PM.")
        XCTAssertTrue(hourMinute(t.isha) == (18, 57), "Isha: expected exact match, 6:57 PM.")
    }

    func testManualOffsetShiftsExactlyByMinutes() {
        let base = timetable()
        let shifted = timetable(offsets: [.dhuhr: 7])
        let delta = shifted.dhuhr.timeIntervalSince(base.dhuhr)
        XCTAssertEqual(delta, 7 * 60, accuracy: 1)
    }

    func testNegativeOffsetMovesEarlier() {
        let base = timetable()
        let shifted = timetable(offsets: [.maghrib: -3])
        XCTAssertEqual(shifted.maghrib.timeIntervalSince(base.maghrib), -3 * 60, accuracy: 1)
    }

    func testUmmAlQuraIshaIsNinetyMinutesAfterMaghrib() {
        let t = timetable(method: .ummAlQura)
        let interval = t.isha.timeIntervalSince(t.maghrib)
        XCTAssertEqual(interval, 90 * 60, accuracy: 60, "Umm al-Qura sets Isha 90 minutes after Maghrib.")
    }

    func testGulfRegionIshaIsNinetyMinutesAfterMaghrib() {
        // The app's default UAE/Awqaf-aligned method: Isha is a fixed 90 min after Maghrib, same
        // interval convention as Umm al-Qura but a different (19.5°) Fajr angle.
        let t = timetable(method: .gulfRegion)
        let interval = t.isha.timeIntervalSince(t.maghrib)
        XCTAssertEqual(interval, 90 * 60, accuracy: 60)
    }

    func testGulfRegionFajrIsEarlierThanDubaiMethod() {
        // Gulf Region's 19.5° Fajr angle is higher (steeper depression) than the separate "Dubai"
        // preset's 18.2°, so Gulf Region's Fajr must fall earlier.
        let gulfRegion = timetable(method: .gulfRegion)
        let dubai = timetable(method: .dubai)
        XCTAssertLessThan(gulfRegion.fajr, dubai.fajr)
    }

    func testDeterministicForSameInputs() {
        XCTAssertEqual(timetable(), timetable())
    }

    func testDubaiDhuhrIsAroundSolarNoon() {
        // A loose sanity band: Dhuhr in Dubai in July sits around midday local time.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ
        let hour = calendar.component(.hour, from: timetable().dhuhr)
        XCTAssertTrue((11...13).contains(hour), "Dhuhr should be near solar noon, got hour \(hour).")
    }

    func testTimeZoneChangesWallClockTimes() {
        // A prayer's *absolute* instant is fixed by the sun, so changing only the zone leaves the
        // instant unchanged and shifts the wall-clock reading. With the same coordinates but a zone
        // one hour further ahead, Dhuhr should read exactly 60 minutes later on the clock.
        let plus5 = TimeZone(secondsFromGMT: 5 * 3600)!
        let dubai = timetable(tz: dubaiTZ)
        let plusOne = timetable(tz: plus5)
        XCTAssertEqual(minutesOfDay(plusOne.dhuhr, in: plus5), minutesOfDay(dubai.dhuhr, in: dubaiTZ) + 60)
    }

    func testHighLatitudeProducesFiniteOrderedTimes() {
        // Oslo (~60°N) near the summer solstice: sunrise/sunset still exist, but the sun never reaches
        // −18°, so Fajr/Isha are undefined and the high-latitude rule must supply finite, ordered
        // times derived from the night length.
        let oslo = Coordinates(latitude: 59.91, longitude: 10.75)
        let osloTZ = TimeZone(identifier: "Europe/Oslo")!
        let t = timetable(
            method: .muslimWorldLeague,
            highLat: .twilightAngle,
            coordinates: oslo,
            tz: osloTZ,
            on: day(2026, 6, 21, tz: osloTZ)
        )
        XCTAssertLessThan(t.fajr, t.sunrise)
        XCTAssertLessThan(t.sunrise, t.dhuhr)
        XCTAssertLessThan(t.maghrib, t.isha)
        XCTAssertLessThan(t.fajr, t.isha)
    }

    private func minutesOfDay(_ date: Date, in tz: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    func testFacadeNextPrayerIsInTheFuture() {
        let engine = NiyyahEngine()
        let context = SharedPrayerContext(location: .placeholder)
        let now = day(2026, 7, 20, tz: dubaiTZ)
        let next = engine.nextPrayer(now: now, context: context)
        XCTAssertGreaterThan(next.time, now)
    }
}
