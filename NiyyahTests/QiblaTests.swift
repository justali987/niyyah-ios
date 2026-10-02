import XCTest
@testable import Niyyah

/// Tests for the Qibla math and the compass angle helper.
final class QiblaTests: XCTestCase {

    func testDubaiBearingIsWestSouthWest() {
        // Dubai → Makkah is roughly west/south-west; a generous band guards against sign/formula slips.
        let bearing = QiblaCalculator.bearing(from: .dubai)
        XCTAssertTrue((240...275).contains(bearing), "Unexpected Dubai Qibla bearing \(bearing)")
    }

    func testDubaiDistanceIsAboutSixteenHundredKm() {
        // Verified independently via a haversine calc against Dubai (25.2048, 55.2708) and Makkah
        // (21.4225, 39.8262): the correct great-circle distance is ~1631 km, not the ~1200 km
        // originally (incorrectly) assumed here.
        let km = QiblaCalculator.distanceMeters(from: .dubai) / 1000
        XCTAssertTrue((1550...1700).contains(km), "Unexpected Dubai→Makkah distance \(km) km")
    }

    func testDistanceFromMakkahIsNearlyZero() {
        XCTAssertLessThan(QiblaCalculator.distanceMeters(from: .makkah), 1000) // < 1 km
    }

    func testBearingIsAlwaysNormalized() {
        let samples = [
            Coordinates(latitude: 51.5, longitude: -0.12),   // London
            Coordinates(latitude: 40.7, longitude: -74.0),   // New York
            Coordinates(latitude: -33.9, longitude: 151.2),  // Sydney
            Coordinates(latitude: 1.35, longitude: 103.8),   // Singapore
            Coordinates(latitude: 55.7, longitude: 37.6)     // Moscow
        ]
        for coordinate in samples {
            let bearing = QiblaCalculator.bearing(from: coordinate)
            XCTAssertTrue((0..<360).contains(bearing), "Bearing \(bearing) not normalized for \(coordinate)")
        }
    }

    /// Moved from `QiblaView.angleDifference` to `QiblaCompass.signedDelta` with the 1c redesign; the
    /// wrap-around behaviour it guards is unchanged and still what drives the "turn left/right" nudge.
    // `signedDelta` is a static on `QiblaCompass`, which is main-actor isolated, so a synchronous
    // nonisolated test could not read it — the three Swift 6 warnings this file carried. Isolating
    // the test is the whole fix: `XCTAssertEqual`'s autoclosures inherit the enclosing isolation, and
    // nothing in production changes. Marking `signedDelta` itself `nonisolated` would also have
    // silenced them, but that is a production change for a test's benefit.
    @MainActor
    func testSignedDeltaWrapsCorrectly() {
        XCTAssertEqual(QiblaCompass.signedDelta(from: 350, to: 10), 20, accuracy: 0.0001)
        XCTAssertEqual(QiblaCompass.signedDelta(from: 10, to: 350), -20, accuracy: 0.0001)
        XCTAssertEqual(QiblaCompass.signedDelta(from: 90, to: 90), 0, accuracy: 0.0001)
    }
}
