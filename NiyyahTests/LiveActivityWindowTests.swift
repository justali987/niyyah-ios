import XCTest
@testable import Niyyah

/// Tests for when Rahmah is allowed to occupy the Dynamic Island.
///
/// The defect behind this file was reported as "why is the Rahmah app in my notch always". It was not
/// a bug in the usual sense: the controller started a Live Activity whenever the feature was on and
/// ended one only when the feature was off, so a countdown to a prayer four hours away sat in the
/// island all day, exactly as written. A Live Activity holds the island for its whole lifetime and
/// iOS gives no way to show one on the Lock Screen alone, so "permanent" was the only setting the
/// feature had.
///
/// `LiveActivityWindow.contains` is the rule that replaced it, kept free of ActivityKit so it can be
/// asserted as arithmetic. What it cannot fix is also worth knowing: starting and ending both need
/// the app to be running, so the window prevents an Activity being *created* at any hour but cannot
/// retire one while the app is closed.
final class LiveActivityWindowTests: XCTestCase {

    private let maghrib = Date(timeIntervalSince1970: 1_700_000_000)

    /// A snapshot with Maghrib `untilNext` away and Asr having started `sinceCurrent` ago.
    private func snapshot(untilNext: TimeInterval, sinceCurrent: TimeInterval) -> TimelineSnapshot {
        let now = maghrib.addingTimeInterval(-untilNext)
        let current = PrayerMoment(
            prayer: .asr,
            time: now.addingTimeInterval(-sinceCurrent),
            dayOffset: 0
        )
        return TimelineSnapshot(
            now: now,
            current: current,
            next: PrayerMoment(prayer: .maghrib, time: maghrib, dayOffset: 0),
            currentStart: current.time,
            progress: 0.5
        )
    }

    private func isShown(untilNext: TimeInterval, sinceCurrent: TimeInterval) -> Bool {
        let snap = snapshot(untilNext: untilNext, sinceCurrent: sinceCurrent)
        return LiveActivityWindow.contains(snapshot: snap, now: snap.now)
    }

    // MARK: - The complaint

    func testTheIslandIsLeftAloneInTheMiddleOfAPeriod() {
        // The reported case, and the one that used to be true all day: Asr began an hour ago and
        // Maghrib is two hours off. Nothing about that moment needs the notch.
        XCTAssertFalse(isShown(untilNext: 2 * 3600, sinceCurrent: 3600))
    }

    func testAFourHourGapIsSilentThroughout() {
        // Walked rather than sampled, because "always" was the complaint: every half hour across a
        // four-hour gap must be quiet except the ends.
        for minutes in stride(from: 45, through: 210, by: 15) {
            let untilNext = TimeInterval(minutes * 60)
            XCTAssertFalse(
                isShown(untilNext: untilNext, sinceCurrent: 4 * 3600 - untilNext),
                "\(minutes) minutes before Maghrib"
            )
        }
    }

    // MARK: - Before

    func testItAppearsHalfAnHourBeforeTheNextMarker() {
        XCTAssertTrue(isShown(untilNext: LiveActivityWindow.lead, sinceCurrent: 4 * 3600))
        XCTAssertTrue(isShown(untilNext: 60, sinceCurrent: 4 * 3600))
    }

    func testItIsStillAbsentAMinuteBeforeTheWindowOpens() {
        XCTAssertFalse(isShown(untilNext: LiveActivityWindow.lead + 60, sinceCurrent: 4 * 3600))
    }

    // MARK: - After

    func testItStaysForAQuarterOfAnHourAfterAMarkerBegins() {
        // Having just heard the athan is the one moment this is genuinely useful, so the trailing
        // window matters more than the leading one. `untilNext` is deliberately huge here: the only
        // reason to show anything is that Asr has just begun.
        XCTAssertTrue(isShown(untilNext: 4 * 3600, sinceCurrent: 60))
        XCTAssertTrue(isShown(untilNext: 4 * 3600, sinceCurrent: LiveActivityWindow.trail))
    }

    func testItGoesOnceTheTrailingWindowHasPassed() {
        XCTAssertFalse(isShown(untilNext: 4 * 3600, sinceCurrent: LiveActivityWindow.trail + 60))
    }

    // MARK: - Boundaries

    func testCloselySpacedMarkersKeepItVisibleThroughout() {
        // Maghrib to Isha is short enough that the trailing and leading windows meet. Nothing should
        // flicker off in between — the gap here is 40 minutes, less than lead plus trail.
        for minutes in stride(from: 0, through: 40, by: 5) {
            let sinceCurrent = TimeInterval(minutes * 60)
            XCTAssertTrue(
                isShown(untilNext: 40 * 60 - sinceCurrent, sinceCurrent: sinceCurrent),
                "\(minutes) minutes into a 40-minute gap"
            )
        }
    }

    // MARK: - Sunrise, which is the one marker that behaves differently here

    func testSunriseOpensTheWindowEvenThoughNoAthanSoundsForIt() {
        // The asymmetry worth pinning. `AthanPlayer` and `NotificationPlanner` iterate `Prayer.salah`
        // and exclude sunrise, each with its own test, because an athan at sunrise would be a call to
        // a prayer that does not exist. The island is the opposite case: sunrise is when the Fajr
        // window closes, which is the most time-critical fact of that hour.
        //
        // Without this test, someone making the app consistent would delete that behaviour as an
        // oversight and nothing would fail.
        let sunrise = maghrib
        let fajr = PrayerMoment(prayer: .fajr, time: sunrise.addingTimeInterval(-77 * 60), dayOffset: 0)
        let now = sunrise.addingTimeInterval(-10 * 60)
        let snap = TimelineSnapshot(
            now: now,
            current: fajr,
            next: PrayerMoment(prayer: .sunrise, time: sunrise, dayOffset: 0),
            currentStart: fajr.time,
            progress: 0.87
        )
        XCTAssertTrue(
            LiveActivityWindow.contains(snapshot: snap, now: now),
            "ten minutes before sunrise, with Fajr still unprayed, is exactly when the countdown earns the island"
        )
    }

    func testSunriseIsStillSubjectToTheSameWindowAsEverythingElse() {
        // Deliberately included is not the same as privileged: an hour out it stays off the island
        // like any other marker.
        let sunrise = maghrib
        let fajr = PrayerMoment(prayer: .fajr, time: sunrise.addingTimeInterval(-77 * 60), dayOffset: 0)
        let now = sunrise.addingTimeInterval(-60 * 60)
        let snap = TimelineSnapshot(
            now: now,
            current: fajr,
            next: PrayerMoment(prayer: .sunrise, time: sunrise, dayOffset: 0),
            currentStart: fajr.time,
            progress: 0.2
        )
        XCTAssertFalse(LiveActivityWindow.contains(snapshot: snap, now: now))
    }

    func testTheWindowsAreTheDocumentedLengths() {
        // Pinned because these two numbers are the whole user-visible behaviour of this file, and a
        // silent change to either is the sort of thing that gets noticed on a device rather than here.
        XCTAssertEqual(LiveActivityWindow.lead, 1800)
        XCTAssertEqual(LiveActivityWindow.trail, 900)
    }
}
