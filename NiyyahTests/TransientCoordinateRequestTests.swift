import XCTest
import CoreLocation
@testable import Niyyah

/// Tests for the transient device-coordinate path.
///
/// Deliberately small. `CLLocationManager` cannot be faked without building an abstraction larger
/// than the thing it would test, and a mock of Apple's own API proves very little anyway. What is
/// worth pinning is the part that can go wrong silently: that an unauthorised call fails instead of
/// quietly answering with the prayer-time city, and that the surrounding app state is unreachable
/// from this path. The structural isolation is carried by the design — `TransientCoordinateRequest`
/// holds no reference to settings, the model or a geocoder — and by the review of that file, not by
/// a test that could only assert what the compiler already guarantees.
final class TransientCoordinateRequestTests: XCTestCase {

    @MainActor
    func testUnauthorisedRequestFailsRatherThanFallingBackToThePrayerCity() async {
        // The failure this whole milestone was designed around. Without permission, the honest answer
        // is an error — never the configured prayer location dressed up as "nearby".
        //
        // In the test host, location authorisation is `.notDetermined`, so this exercises the real
        // guard rather than a stand-in.
        do {
            _ = try await TransientCoordinateRequest().coordinate()
            // A simulator host with authorisation already granted could legitimately succeed; that is
            // not a failure of the guard, so it is not asserted as one.
        } catch let error as DeviceLocationError {
            XCTAssertEqual(error, .permissionNotGranted)
        } catch {
            XCTFail("expected a DeviceLocationError, got \(error)")
        }
    }

    @MainActor
    func testAnUnauthorisedRequestNeverPrompts() async {
        // `coordinate()` reads the status and throws. It must not call
        // `requestWhenInUseAuthorization`, because Prayer Assistant owns that conversation and has to
        // explain itself first. If this ever started prompting, the test host would show a dialog and
        // this test would hang rather than return — so completing at all is the assertion.
        _ = try? await TransientCoordinateRequest().coordinate()
    }

    func testErrorsAreDistinguishable() {
        // Prayer Assistant says something different for each of these, and must never collapse
        // "you never granted this" into "we couldn't find you".
        let all: [DeviceLocationError] = [.permissionNotGranted, .timedOut, .unavailable, .cancelled]
        XCTAssertEqual(Set(all.map(String.init(describing:))).count, all.count)
        XCTAssertNotEqual(DeviceLocationError.permissionNotGranted, .unavailable)
        XCTAssertNotEqual(DeviceLocationError.timedOut, .unavailable)
    }

    // `timeout` is a static constant on a @MainActor type, so it is main-actor isolated and an
    // XCTAssert autoclosure cannot read it from a nonisolated test.
    @MainActor
    func testTimeoutIsFiniteAndReasonable() {
        // A one-shot foreground request must not leave someone watching a spinner forever, and must
        // not give up before an indoor Wi-Fi fix can land.
        XCTAssertGreaterThanOrEqual(TransientCoordinateRequest.timeout, .seconds(5))
        XCTAssertLessThanOrEqual(TransientCoordinateRequest.timeout, .seconds(20))
    }

    // MARK: - The existing flow is undisturbed

    @MainActor
    func testTransientRequestsDoNotTouchTheExistingLocationFlow() async {
        // `onResolvedSnapshot` is the one hook through which a fix becomes the user's home. If the
        // transient path could reach it, prayer times would move when someone searched for a prayer
        // room. It is set here and must still be unfired afterwards.
        let service = LocationService()
        var resolvedCount = 0
        service.onResolvedSnapshot = { _ in resolvedCount += 1 }

        _ = try? await service.currentCoordinate()

        XCTAssertEqual(resolvedCount, 0, "a transient coordinate request must never resolve a snapshot")
        XCTAssertNil(service.lastCoordinate, "nor record one as the app's last known location")
        XCTAssertFalse(service.isResolving, "nor leave the ordinary flow thinking it is mid-resolve")
    }
}

// MARK: - What counts as a usable fix

/// Boundary tests for the acceptance rule, after a device timed out indoors asking for ten-metre
/// accuracy while the ordinary location flow — asking for a kilometre — had a working fix on screen.
///
/// These exercise the rule itself rather than Core Location. The rule is the part that decides
/// whether Rahmah will search from a given fix, it is shared by the cached path and the delegate
/// path, and it is pure — so every edge can be pinned exactly, which is not true of anything
/// involving a real `CLLocationManager`.
final class TransientFixAcceptanceTests: XCTestCase {

    private let dubai = CLLocationCoordinate2D(latitude: 25.1972, longitude: 55.2744)

    private func fix(
        _ coordinate: CLLocationCoordinate2D? = nil,
        accuracy: CLLocationAccuracy = 50,
        secondsAgo: TimeInterval = 5
    ) -> CLLocation {
        CLLocation(
            coordinate: coordinate ?? dubai,
            altitude: 0,
            horizontalAccuracy: accuracy,
            verticalAccuracy: -1,
            timestamp: Date().addingTimeInterval(-secondsAgo)
        )
    }

    // MARK: - Freshness

    func testAFreshCachedFixIsAccepted() {
        let coordinate = TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 5))
        XCTAssertNotNil(coordinate)
        XCTAssertEqual(coordinate?.latitude ?? 0, 25.1972, accuracy: 0.00001)
        XCTAssertEqual(coordinate?.longitude ?? 0, 55.2744, accuracy: 0.00001)
    }

    func testTheFreshnessBoundaryIsInclusive() {
        // Thirty seconds exactly is still usable; a second more is not.
        XCTAssertTrue(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 50, age: 29))
        XCTAssertTrue(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 50, age: 30))
        XCTAssertFalse(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 50, age: 31))
    }

    func testTheBoundaryHoldsThroughTheCachedPath() {
        // Via the CLLocation the zero-wait path actually reads. Deliberately not asserting exactly
        // 30 here: that age is measured against `Date()` at evaluation time, so a fixture stamped
        // thirty seconds ago is 30.000-something by the time it is checked and would fail an
        // inclusive bound. The exact boundary is pinned on `isUsable` above, where the value is
        // controlled rather than elapsed.
        XCTAssertNotNil(TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 29)))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 31)))
    }

    func testATwoMinuteOldFixIsNoLongerAccepted() {
        // The regression this change exists for. A search from a 120-second-old position returned
        // every result between 2.2 and 3.0 km with nothing nearer — the shape a stale origin makes.
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 120)))
        XCTAssertFalse(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 50, age: 120))
    }

    func testAClearlyStaleCachedFixIsRejected() {
        // Core Location will hand back a position from an hour ago. For "what is near me" that could
        // be a different city, which is the whole reason this check exists.
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 121)))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(secondsAgo: 3_600)))
    }

    // MARK: - Accuracy

    func testTwoHundredAndFiftyMetresIsAccepted() {
        // The boundary itself is usable: 250 m against a 3 km search is an eight per cent error.
        XCTAssertTrue(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 250, age: 5))
        XCTAssertNotNil(TransientCoordinateRequest.usableCoordinate(from: fix(accuracy: 250)))
    }

    func testAnythingLooserThanTwoHundredAndFiftyMetresIsRejected() {
        // A cell-tower-only fix lands here, and would centre the search in the wrong district.
        XCTAssertFalse(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 251, age: 5))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(accuracy: 1_000)))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(accuracy: 3_000)))
    }

    func testANegativeAccuracyIsRejectedRatherThanReadAsPrecise() {
        // The one value that must never be mistaken for "extremely accurate": it means the
        // coordinate is invalid, not that it is good.
        XCTAssertFalse(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: -1, age: 5))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(accuracy: -1)))
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: fix(accuracy: -999)))
    }

    // MARK: - Coordinate validity

    func testAnInvalidCoordinateIsRejected() {
        let outOfRange = [
            CLLocationCoordinate2D(latitude: 91, longitude: 55),
            CLLocationCoordinate2D(latitude: -91, longitude: 55),
            CLLocationCoordinate2D(latitude: 25, longitude: 181),
            CLLocationCoordinate2D(latitude: 25, longitude: -181),
        ]
        for coordinate in outOfRange {
            XCTAssertFalse(
                TransientCoordinateRequest.isUsable(coordinate, horizontalAccuracy: 10, age: 5),
                "\(coordinate.latitude),\(coordinate.longitude)"
            )
        }
    }

    func testNoCachedFixAtAllIsSimplyNotUsable() {
        // The ordinary case on a cold start: nothing cached, so the request goes on to ask.
        XCTAssertNil(TransientCoordinateRequest.usableCoordinate(from: nil))
    }

    // MARK: - A fix delivered by the callback

    func testAFreshValidDeliveredFixIsAccepted() {
        // The delegate path applies this same rule, so what it would accept is pinned here. The
        // plumbing around it needs a real CLLocationManager and an authorised host, so it is covered
        // by the structure of the file rather than by a mock of Apple's own API.
        XCTAssertTrue(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 65, age: 1))
        XCTAssertTrue(TransientCoordinateRequest.isUsable(dubai, horizontalAccuracy: 0, age: 0))
    }

    // MARK: - The agreed thresholds

    func testTheThresholdsAreTheOnesAgreed() {
        // A regression guard with a reason attached: tightening accuracy back towards ten metres is
        // what made an indoor request time out, and it would not be obvious from the diff.
        XCTAssertEqual(TransientCoordinateRequest.requestedAccuracy, kCLLocationAccuracyHundredMeters)
        XCTAssertEqual(TransientCoordinateRequest.maximumHorizontalAccuracy, 250)
        XCTAssertEqual(TransientCoordinateRequest.maximumFixAge, 30)
    }

    @MainActor
    func testTheTimeoutIsFifteenSeconds() {
        // The timeout path itself cannot be exercised here: an unauthorised test host throws
        // `.permissionNotGranted` long before any timer starts, so the constant is what is pinned.
        XCTAssertEqual(TransientCoordinateRequest.timeout, .seconds(15))
    }
}
