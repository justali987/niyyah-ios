import XCTest
@testable import Niyyah

/// Winter prayer-time checks for Dubai, and the worksheet generator for verifying them.
///
/// **What this file does and does not establish.** Rahmah's `.dubai` method is calibrated against a
/// full month of real July 2026 timings and confirmed digit-for-digit against IACAD's own page for
/// 2026-07-21 (see `PrayerEngineTests`). No equivalent real-data check exists for winter, because
/// IACAD publishes prayer times only as a same-day widget — no date picker, no API, no downloadable
/// calendar anywhere on their properties. That was confirmed directly, with working browser access,
/// rather than assumed.
///
/// So nothing here claims winter accuracy. These tests assert only what can be established without an
/// authoritative winter table: that the astronomy behaves correctly through the year's most extreme
/// sun declination, and that no seasonal discontinuity or sign error has crept in. A real accuracy
/// check needs a human to supply a December calendar from a trusted source — see
/// `docs/WINTER-PRAYER-TIME-VALIDATION.md`, and `testPrintDecemberWorksheetForHumanComparison` at the
/// bottom of this file, which generates the comparison column from the live engine.
final class WinterPrayerTimeValidationTests: XCTestCase {

    private let calculator = AstronomicalPrayerCalculator()
    private let dubaiTZ = TimeZone(identifier: "Asia/Dubai")!
    private let allDecemberDays = Array(1...31)

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func timetable(on date: Date) -> PrayerTimetable {
        calculator.timetable(
            for: date,
            coordinates: .dubai,
            configuration: PrayerCalculationConfiguration(
                method: .dubai,
                madhhab: .standard,
                highLatitudeRule: .middleOfNight,
                manualOffsets: [:]
            ),
            timeZone: dubaiTZ
        )
    }

    private func december(_ d: Int) -> PrayerTimetable { timetable(on: day(2026, 12, d)) }

    private func minutes(_ date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = dubaiTZ
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    private func clock(_ date: Date) -> String {
        let m = minutes(date)
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    /// The six prayers as key paths, so each test can walk them without repeating itself.
    private let prayers: [(name: String, path: KeyPath<PrayerTimetable, Date>)] = [
        ("Fajr", \.fajr),
        ("Sunrise", \.sunrise),
        ("Dhuhr", \.dhuhr),
        ("Asr", \.asr),
        ("Maghrib", \.maghrib),
        ("Isha", \.isha)
    ]

    /// Left-pads to a fixed column width. Used by the worksheet instead of `String(format:)` with
    /// `%@`, which relies on NSString bridging.
    private func column(_ text: String, _ width: Int) -> String {
        text.count >= width ? text : text + String(repeating: " ", count: width - text.count)
    }

    // MARK: - Ordering holds all month

    func testPrayersStayInOrderEveryDayOfDecember() {
        // The most important seasonal property. A sign error or a mishandled negative declination
        // shows up here first, on the days when the sun is lowest.
        for d in allDecemberDays {
            let t = december(d)
            XCTAssertLessThan(t.fajr, t.sunrise, "December \(d)")
            XCTAssertLessThan(t.sunrise, t.dhuhr, "December \(d)")
            XCTAssertLessThan(t.dhuhr, t.asr, "December \(d)")
            XCTAssertLessThan(t.asr, t.maghrib, "December \(d)")
            XCTAssertLessThan(t.maghrib, t.isha, "December \(d)")
        }
    }

    // MARK: - The solstice behaves like the solstice

    func testTheShortestDayOfDecemberFallsAtTheSolstice() {
        // A real astronomical check that needs no prayer-time authority: daylight must bottom out at
        // the December solstice, the 21st in 2026.
        //
        // Asserted loosely, for a measured reason. Daylight changes by *seconds* per day either side
        // of the solstice, so once rounded to whole minutes a wide band of dates ties at the
        // minimum — the engine's real output ties at 640 minutes on 17, 19, 21, 23, 25 and 27
        // December, alternating with 641 on the even days in between. A first version of this test
        // demanded the tie fall inside 19–24 and failed on that rounding pattern, not on anything
        // astronomical. What is genuinely checkable is that the flat region is centred on the
        // solstice and that the month's ends are longer than its middle.
        //
        // Note this measures Maghrib − Sunrise, which carries the method's +3 and −3 adjustments and
        // so runs six minutes longer than true daylight. That is a constant offset, so it cancels
        // out of every day-to-day comparison below.
        let daylight = Dictionary(uniqueKeysWithValues: allDecemberDays.map { d -> (Int, Int) in
            let t = december(d)
            return (d, minutes(t.maghrib) - minutes(t.sunrise))
        })
        let shortest = daylight.values.min()!
        let shortestDays = daylight.filter { $0.value == shortest }.keys.sorted()

        XCTAssertLessThanOrEqual(
            daylight[21]! - shortest, 1,
            "December 21 should itself sit at the month's minimum, give or take a minute of rounding"
        )
        XCTAssertTrue(
            shortestDays.allSatisfy { abs($0 - 21) <= 7 },
            "the flat minimum should be centred on the solstice, got December \(shortestDays)"
        )
        XCTAssertGreaterThanOrEqual(
            daylight[1]! - shortest, 4,
            "1 December should be meaningfully longer than the solstice"
        )
        XCTAssertGreaterThanOrEqual(
            daylight[31]! - shortest, 1,
            "31 December should already be lengthening again"
        )
    }

    func testDecemberDaysAreShorterThanJulyDays() {
        // Dubai sits well north of the tropics, so winter daylight must be materially shorter than
        // summer daylight. Catches a declination sign error that ordering alone would not reveal.
        let july = timetable(on: day(2026, 7, 21))
        let summer = minutes(july.maghrib) - minutes(july.sunrise)
        let winter = minutes(december(21).maghrib) - minutes(december(21).sunrise)
        XCTAssertGreaterThan(summer - winter, 90, "summer \(summer) min vs winter \(winter) min")
    }

    // MARK: - No discontinuity

    func testTimesMoveSmoothlyFromDayToDay() {
        // Prayer times drift by roughly a minute a day at this latitude. A jump of any real size means
        // a discontinuity — a DST artefact, a rounding cliff, a midnight-crossing bug — and none of
        // those would be visible in a single-date check.
        for (name, path) in prayers {
            let daily = allDecemberDays.map { minutes(december($0)[keyPath: path]) }
            for i in 1..<daily.count {
                let delta = abs(daily[i] - daily[i - 1])
                XCTAssertLessThanOrEqual(
                    delta, 5,
                    "\(name) moved \(delta) min between December \(i) and \(i + 1) — about 1 expected"
                )
            }
        }
    }

    func testTheUAEHasNoDaylightSavingToTripOver() {
        // Asia/Dubai observes no DST, so the offset must stay a flat +4 all month. Pinned because the
        // engine's seasonal behaviour is only trustworthy if the zone is not shifting underneath it.
        for d in allDecemberDays {
            XCTAssertEqual(dubaiTZ.secondsFromGMT(for: day(2026, 12, d)), 4 * 3600, "December \(d)")
        }
    }

    // MARK: - Gross-error bands

    func testEveryDecemberTimeLandsInItsPlausibleBand() {
        // Deliberately wide. These are gross-error guards — they would catch a timezone slip, a
        // swapped prayer, or an angle applied to the wrong horizon — and they are explicitly NOT an
        // accuracy check. Whether these match Awqaf's actual winter table to the minute is a separate
        // and still-unresolved question that needs the real calendar.
        let bands: [String: ClosedRange<Int>] = [
            "Fajr": (5 * 60)...(6 * 60),
            "Sunrise": (6 * 60 + 30)...(7 * 60 + 20),
            "Dhuhr": (11 * 60 + 50)...(12 * 60 + 40),
            "Asr": (15 * 60)...(16 * 60),
            "Maghrib": (17 * 60)...(18 * 60),
            "Isha": (18 * 60)...(19 * 60 + 30)
        ]
        for d in allDecemberDays {
            let t = december(d)
            for (name, path) in prayers {
                let time = t[keyPath: path]
                guard let band = bands[name] else {
                    XCTFail("no plausible band declared for \(name)")
                    continue
                }
                XCTAssertTrue(
                    band.contains(minutes(time)),
                    "\(name) on December \(d) was \(clock(time)), outside the plausible band"
                )
            }
        }
    }

    func testIshaStaysAnAngleAndDoesNotCollapseToAFixedInterval() {
        // `.dubai` places Isha at 18.2° below the horizon, not at a fixed 90 minutes after Maghrib —
        // which is what `.gulfRegion` and `.ummAlQura` do. A constant interval across the month would
        // mean the angle had silently stopped being applied.
        let intervals = allDecemberDays.map { d -> Int in
            let t = december(d)
            return minutes(t.isha) - minutes(t.maghrib)
        }
        for (i, interval) in intervals.enumerated() {
            XCTAssertTrue(
                (60...110).contains(interval),
                "Isha was \(interval) min after Maghrib on December \(i + 1)"
            )
        }
        XCTAssertNotEqual(
            intervals.min(), intervals.max(),
            "a constant interval would mean the Isha angle is not being used"
        )
    }

    // MARK: - Determinism

    func testDecemberOutputIsDeterministic() {
        // The worksheet below is only worth comparing against if the same date always gives the same
        // answer.
        for d in [1, 15, 21, 31] {
            XCTAssertEqual(minutes(december(d).fajr), minutes(december(d).fajr))
            XCTAssertEqual(minutes(december(d).isha), minutes(december(d).isha))
        }
    }

    // MARK: - The worksheet

    func testPrintDecemberWorksheetForHumanComparison() {
        // Not an accuracy assertion — a generator. This prints what Rahmah actually computes for
        // Dubai across December 2026, so the winter check can be done exactly the way July's was: set
        // a trusted source's December calendar beside this column and read off the differences.
        //
        // It lives in the test suite rather than in a document so the numbers are always the live
        // engine's own output at the commit being checked, and nobody has to trust a table that a
        // person or a model typed out by hand.
        let rows = allDecemberDays.map { d -> String in
            let t = december(d)
            let day = column(String(d), 7)
            return day + prayers.map { column(clock(t[keyPath: $0.path]), 9) }.joined()
        }

        let header = [
            "",
            "=== RAHMAH COMPUTED PRAYER TIMES - DUBAI, DECEMBER 2026 ===",
            "Method .dubai: Fajr 18.2, Isha 18.2, adjustments Sunrise -3 / Dhuhr +3 / Asr +1 / Maghrib +3 / Isha -1",
            "Coordinates \(Coordinates.dubai.latitude), \(Coordinates.dubai.longitude) - Asia/Dubai (UTC+4, no DST)",
            "",
            // Built with the same `column` widths as the rows, so they cannot drift apart.
            column("Day", 7) + prayers.map { column($0.name, 9) }.joined(),
            column("---", 7) + prayers.map { _ in column("-----", 9) }.joined()
        ]
        let footer = [
            "",
            "Compare against a trusted December calendar (Athan Pro, Dulook DXB, or IACAD's",
            "same-day widget read on the day itself).",
            "See docs/WINTER-PRAYER-TIME-VALIDATION.md for how to record the comparison.",
            "=== END WORKSHEET ===",
            ""
        ]
        print((header + rows + footer).joined(separator: "\n"))

        XCTAssertEqual(rows.count, 31, "a full month must be printed, or the comparison has gaps")
    }
}
