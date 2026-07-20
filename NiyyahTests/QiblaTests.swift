import XCTest
@testable import Niyyah

/// Tests for the Qibla math and the compass angle helper.
final class QiblaTests: XCTestCase {

    func testDubaiBearingIsWestSouthWest() {
        // Dubai → Makkah is roughly west/south-west; a generous band guards against sign/formula slips.
        let bearing = QiblaCalculator.bearing(from: .dubai)
        XCTAssertTrue((240...275).contains(bearing), "Unexpected Dubai Qibla bearing \(bearing)")
    }

    func testDubaiDistanceIsAboutTwelveHundredKm() {
        let km = QiblaCalculator.distanceMeters(from: .dubai) / 1000
        XCTAssertTrue((1000...1400).contains(km), "Unexpected Dubai→Makkah distance \(km) km")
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

    func testAngleDifferenceWrapsCorrectly() {
        XCTAssertEqual(QiblaView.angleDifference(from: 350, to: 10), 20, accuracy: 0.0001)
        XCTAssertEqual(QiblaView.angleDifference(from: 10, to: 350), -20, accuracy: 0.0001)
        XCTAssertEqual(QiblaView.angleDifference(from: 90, to: 90), 0, accuracy: 0.0001)
    }
}
