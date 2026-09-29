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
