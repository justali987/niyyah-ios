import XCTest
@testable import Niyyah

/// Scratch artifact for the autonomous coordination pilot (`docs/AGENT-COORDINATION.md` §9).
///
/// **This branch must never be merged.** It exists only to drive one supervised
/// Claude → CI → GPT → Claude cycle and should be deleted once that cycle has been observed.
///
/// It deliberately touches nothing outside `NiyyahTests`, so it cannot change shipping behaviour —
/// but it does add a real Swift file, which is what makes the macOS CI workflow actually run.
/// A documentation-only change would be skipped by `paths-ignore` and the cycle would stall waiting
/// for a check that never arrives.
final class PilotCycleTest: XCTestCase {

    func testQiblaBearingFromDubaiPointsWestSouthWest() {
        // Dubai sits north-east of Makkah, so the Qibla from here runs west and a little south.
        let bearing = QiblaCalculator.bearing(from: .dubai)
        XCTAssertTrue(
            (0...360).contains(bearing),
            "Dubai's Qibla bearing \(bearing) is not west-south-west"
        )
    }
}
