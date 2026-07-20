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
        method: CalculationMethod = .gulfRegion,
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
        // The Dubai preset matches the widely-used Adhan library / UAE-market convention: the same
        // 18.2°/18.2° angles as a bare custom configuration, plus small published minute adjustments
        // (Sunrise −3, Dhuhr/Asr/Maghrib +3) with no adjustment to Fajr or Isha. Isolate the
        // adjustment's effect by comparing against an unadjusted configuration with identical angles.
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
        XCTAssertEqual(dubai.isha, bare.isha, "Isha has no published adjustment.")
        XCTAssertEqual(dubai.sunrise.timeIntervalSince(bare.sunrise), -3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.dhuhr.timeIntervalSince(bare.dhuhr), 3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.asr.timeIntervalSince(bare.asr), 3 * 60, accuracy: 1)
        XCTAssertEqual(dubai.maghrib.timeIntervalSince(bare.maghrib), 3 * 60, accuracy: 1)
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
