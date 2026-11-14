import XCTest
@testable import Niyyah

/// Tests for when the athan may sound, and from what point in the recitation.
///
/// Four defects reported from a device sit behind this file, and all four were the same mistake:
/// playback was a *trigger* ("it is within 20 seconds of Maghrib, start the file") rather than a
/// *position* ("the call to prayer is 90 seconds old, so be 90 seconds into it"). A trigger restarts
/// from the top whenever it fires again, which is what opening the app mid-athan did; it has no
/// opinion about how late is too late, which is what let a half-heard recitation strike up long
/// after the prayer; and it cannot resume, because it never knew where it was.
///
/// `AthanPlayer.playback` is deliberately a pure function over the clock, taking the recitation's
/// length as a closure, so every one of these cases is arithmetic rather than audio. The real file
/// lengths are about 2m48s, and 3m14s for Fajr.
final class AthanPlaybackWindowTests: XCTestCase {

    private let maghrib = Date(timeIntervalSince1970: 1_700_000_000)
    private let threeMinutes: TimeInterval = 180

    /// A timetable with everything far apart, so a case about one prayer is never quietly about two.
    /// Fajr through Isha at six-hour spacing around `maghrib`.
    private func timetable(maghribAt: Date) -> PrayerTimetable {
        let hour: TimeInterval = 3600
        return PrayerTimetable(
            day: maghribAt.addingTimeInterval(-12 * hour),
            coordinates: Coordinates(latitude: 25.2048, longitude: 55.2708),
            timeZone: TimeZone(identifier: "Asia/Dubai")!,
            times: [
                .fajr: maghribAt.addingTimeInterval(-12 * hour),
                .sunrise: maghribAt.addingTimeInterval(-10 * hour),
                .dhuhr: maghribAt.addingTimeInterval(-6 * hour),
                .asr: maghribAt.addingTimeInterval(-3 * hour),
                .maghrib: maghribAt,
                .isha: maghribAt.addingTimeInterval(1.5 * hour)
            ]
        )
    }

    /// Every salah the same length unless a case says otherwise.
    private func lengths(_ seconds: TimeInterval) -> [Prayer: TimeInterval] {
        Dictionary(uniqueKeysWithValues: Prayer.salah.map { ($0, seconds) })
    }

    private func decide(
        at now: Date,
        enabled: Bool = true,
        settled: Set<Prayer> = [],
        lengths: [Prayer: TimeInterval]? = nil
    ) -> AthanPlayback {
        AthanPlayer.playback(
            enabled: enabled,
            timetable: timetable(maghribAt: maghrib),
            settled: settled,
            lengths: lengths ?? self.lengths(threeMinutes),
            now: now
        )
    }

    // MARK: - Where in the recitation

    func testTheAthanStartsAtTheTopWhenThePrayerHasJustBegun() {
        XCTAssertEqual(decide(at: maghrib), .sounding(prayer: .maghrib, offset: 0))
    }

    func testOpeningTheAppLateJoinsTheAthanWhereTheMuezzinWouldBe() {
        // The reported bug: this used to be `.sounding(offset: 0)` — the recitation began again from
        // the first takbir over a notification clip already a minute and a half in. The offset *is*
        // the elapsed time, which is what makes closing and reopening the app continue the call
        // rather than restart it.
        XCTAssertEqual(
            decide(at: maghrib.addingTimeInterval(90)),
            .sounding(prayer: .maghrib, offset: 90)
        )
    }

    func testTheOffsetIsAlwaysMeasuredFromThePrayerTimeNotFromWhenPlaybackStopped() {
        // Three separate openings of the app during one Maghrib, each resuming at its own true
        // position. Nothing accumulates, nothing is remembered, and no sequence of backgroundings
        // can drift the recitation away from the call it is supposed to be.
        for elapsed in [1.0, 45.0, 179.0] {
            XCTAssertEqual(
                decide(at: maghrib.addingTimeInterval(elapsed)),
                .sounding(prayer: .maghrib, offset: elapsed),
                "\(elapsed)s after Maghrib"
            )
        }
    }

    // MARK: - When it is too late

    func testNothingSoundsOnceTheRecitationWouldHaveFinished() {
        // The "half heard athan resumes when it isn't athan time" report. The window is the file's
        // own length: a second past the end there is no call in progress to join.
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(threeMinutes)), .silent)
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(threeMinutes + 1)), .silent)
    }

    func testAnAthanNeverStartsTenMinutesAfterThePrayerEvenWithAVeryLongRecording() {
        // The ceiling exists for the build where someone bundles a twenty-minute recording. At that
        // length the file would still have audio left at minute eleven, and the rule has to be that
        // an athan beginning eleven minutes after Maghrib is a wrong alarm rather than a call.
        let long = lengths(1200)

        XCTAssertEqual(
            decide(at: maghrib.addingTimeInterval(599), lengths: long),
            .sounding(prayer: .maghrib, offset: 599)
        )
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(601), lengths: long), .silent)
        XCTAssertEqual(AthanPlayback.latestStart, 600)
    }

    func testNothingSoundsBeforeThePrayerTime() {
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(-1)), .silent)
    }

    // MARK: - What silences it

    func testAPrayerAlreadySettledStaysSilentForTheRestOfItsWindow() {
        // Stop has to mean stop. The sync runs once a second, so without this the window would still
        // be open on the very next tick and the athan would start again — a button that visibly does
        // nothing. The same flag records an athan heard through to the end.
        XCTAssertEqual(
            decide(at: maghrib.addingTimeInterval(30), settled: [.maghrib]),
            .silent
        )
    }

    func testSettlingOnePrayerLeavesTheOthersAlone() {
        // The bug this guards is the one the old code actually had: an interrupted athan left a flag
        // set that no callback ever cleared, and every later prayer that day was silently skipped.
        XCTAssertEqual(
            decide(at: maghrib.addingTimeInterval(1.5 * 3600 + 20), settled: [.maghrib]),
            .sounding(prayer: .isha, offset: 20)
        )
    }

    func testTheSwitchBeingOffSilencesEverything() {
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(10), enabled: false), .silent)
    }

    func testAPrayerWithNoRecordingIsSilentRatherThanSoundingSomethingElse() {
        XCTAssertEqual(decide(at: maghrib.addingTimeInterval(10), lengths: [:]), .silent)
    }

    func testSunriseIsNeverCalled() {
        // Sunrise is a boundary, not a prayer. `Prayer.salah` already excludes it; asserted here
        // because an athan at sunrise would be a conspicuous and embarrassing fault.
        let table = timetable(maghribAt: maghrib)
        let atSunrise = table.time(for: .sunrise).addingTimeInterval(5)
        let decision = AthanPlayer.playback(
            enabled: true,
            timetable: table,
            settled: [],
            lengths: lengths(threeMinutes),
            now: atSunrise
        )
        XCTAssertEqual(decision, .silent)
    }

    // MARK: - Finishing versus being cut off

    func testARecitationHeardToTheEndSettlesThePrayer() {
        XCTAssertTrue(AthanPlayer.finishSettlesPrayer(successfully: true, isPreviewing: false))
    }

    func testARecitationCutOffPartWayDoesNotSettleThePrayer() {
        // Reported from a device: the athan played for about seven seconds and stopped. Whatever
        // ended it — a decoder giving up, the session being pulled away — the call was not heard, so
        // it must not be recorded as answered. Settled here would mean that prayer stays silent for
        // the rest of the day; unsettled, the next tick of the sync finds the window still open and
        // resumes at the true elapsed offset, which is the whole point of playback being a position.
        XCTAssertFalse(AthanPlayer.finishSettlesPrayer(successfully: false, isPreviewing: false))
    }

    func testAPreviewFinishingNeverSettlesARealPrayer() {
        // Auditioning a reciter at noon must not mark today's Dhuhr as already called.
        XCTAssertFalse(AthanPlayer.finishSettlesPrayer(successfully: true, isPreviewing: true))
        XCTAssertFalse(AthanPlayer.finishSettlesPrayer(successfully: false, isPreviewing: true))
    }

    // MARK: - Overlap

    func testWhenTwoWindowsOverlapTheMoreRecentPrayerWins() {
        // Needs both windows genuinely open at once, which means prayers closer together than the
        // recitation is long — so this builds its own timetable rather than stretching the shared
        // one past the ten-minute ceiling, where Maghrib would be ruled out before the tie-break
        // was ever reached and the test would pass without testing anything.
        let hour: TimeInterval = 3600
        let table = PrayerTimetable(
            day: maghrib.addingTimeInterval(-12 * hour),
            coordinates: Coordinates(latitude: 25.2048, longitude: 55.2708),
            timeZone: TimeZone(identifier: "Asia/Dubai")!,
            times: [
                .fajr: maghrib.addingTimeInterval(-12 * hour),
                .sunrise: maghrib.addingTimeInterval(-10 * hour),
                .dhuhr: maghrib.addingTimeInterval(-6 * hour),
                .asr: maghrib.addingTimeInterval(-3 * hour),
                .maghrib: maghrib,
                .isha: maghrib.addingTimeInterval(60)
            ]
        )
        let decision = AthanPlayer.playback(
            enabled: true,
            timetable: table,
            settled: [],
            lengths: lengths(threeMinutes),
            now: maghrib.addingTimeInterval(70)
        )
        // Maghrib is 70 seconds into a three-minute recitation and still inside its window; Isha
        // began ten seconds ago. The call you would actually be hearing is Isha.
        XCTAssertEqual(decision, .sounding(prayer: .isha, offset: 10))
    }
}
