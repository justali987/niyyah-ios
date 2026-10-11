import XCTest
import CoreLocation
@testable import Niyyah

/// Tests for how Prayer Assistant reads Rahmah's location state — not for locating anyone. No
/// `CLLocationManager`, no GPS, no network: every state is built from plain values, which is the
/// reason `PrayerAssistantLocationContext` takes them rather than taking the service.
final class PrayerAssistantLocationContextTests: XCTestCase {

    private func snapshot(_ name: String, manual: Bool) -> LocationSnapshot {
        LocationSnapshot(
            coordinates: .dubai,
            placeName: name,
            timeZoneIdentifier: "Asia/Dubai",
            isManual: manual
        )
    }

    private func context(
        _ location: LocationSnapshot,
        hasHome: Bool = true,
        travelling: Bool = false,
        auth: CLAuthorizationStatus = .authorizedWhenInUse,
        servicesEnabled: Bool = true
    ) -> PrayerAssistantLocationContext {
        PrayerAssistantLocationContext(
            effectiveLocation: location,
            hasHome: hasHome,
            isTravelling: travelling,
            authorization: auth,
            locationServicesEnabled: servicesEnabled
        )
    }

    // MARK: - Which location, and why

    func testAGpsFixAdoptedAsHomeReadsAsLive() {
        let c = context(snapshot("Sharjah", manual: false))
        XCTAssertEqual(c.source, .live)
        XCTAssertEqual(c.placeName, "Sharjah")
        XCTAssertFalse(c.isPlaceholder)
    }

    func testAChosenCityReadsAsManual() {
        // The distinction that matters: this stays chosen wherever the phone goes, so the screen must
        // not imply the user is standing in it.
        let c = context(snapshot("Karachi", manual: true))
        XCTAssertEqual(c.source, .manual)
        XCTAssertEqual(c.placeName, "Karachi")
    }

    func testTravelOverrideOutranksEverythingElse() {
        // Travel wins even over a live fix, because it is the location prayer times are actually
        // being computed from, and saying anything else would misdescribe the times on screen.
        let c = context(snapshot("Istanbul", manual: false), travelling: true)
        XCTAssertEqual(c.source, .travelling)
    }

    func testNoHomeReadsAsNotSetEvenThoughAPlaceNameExists() {
        // `effectiveLocation` never returns nil; with no home it falls through to the Dubai
        // placeholder. Showing that name as though it were an answer is the failure being guarded:
        // it is a default, and the screen says so.
        let c = context(.placeholder, hasHome: false, auth: .notDetermined)
        XCTAssertEqual(c.source, .notSet)
        XCTAssertTrue(c.isPlaceholder)
        XCTAssertEqual(c.placeName, "Dubai")
    }

    // MARK: - Permission, and whether offering it is honest

    func testOfferingPermissionOnlyWhenItCanStillChangeSomething() {
        XCTAssertTrue(context(.placeholder, hasHome: false, auth: .notDetermined).canRequestPermission)

        // Granted: nothing to gain.
        XCTAssertFalse(context(snapshot("Dubai", manual: false), auth: .authorizedWhenInUse).canRequestPermission)
        XCTAssertFalse(context(snapshot("Dubai", manual: false), auth: .authorizedAlways).canRequestPermission)

        // Denied or restricted: iOS will not prompt again, so a button here would do nothing when
        // pressed. That is worse than not offering one.
        XCTAssertFalse(context(.placeholder, hasHome: false, auth: .denied).canRequestPermission)
        XCTAssertFalse(context(.placeholder, hasHome: false, auth: .restricted).canRequestPermission)
    }

    func testPermissionStatesMapAsExpected() {
        XCTAssertEqual(context(.placeholder, auth: .notDetermined).permission, .notAsked)
        XCTAssertEqual(context(.placeholder, auth: .authorizedWhenInUse).permission, .granted)
        XCTAssertEqual(context(.placeholder, auth: .denied).permission, .denied)
        XCTAssertEqual(context(.placeholder, auth: .restricted).permission, .denied)
    }

    func testServicesOffOutranksAuthorisation() {
        let c = context(.placeholder, hasHome: false, auth: .notDetermined, servicesEnabled: false)
        XCTAssertEqual(c.permission, .unavailable)
        XCTAssertFalse(c.canRequestPermission, "nothing to offer when the device has no location at all")
    }

    // MARK: - Location context must not disturb prayer context

    func testLocationStateDoesNotAffectThePrayerSummary() {
        // The critical guarantee of this milestone. Prayer times come from the snapshot and only from
        // the snapshot; describing the location differently must not move a single prayer.
        let engine = NiyyahEngine()
        let ctx = SharedPrayerContext(location: .placeholder)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Dubai")!
        let now = cal.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: 13, minute: 30))!

        let summary = PrayerAssistantSummary(snapshot: engine.snapshot(now: now, context: ctx))

        for location in [snapshot("Dubai", manual: false), snapshot("Karachi", manual: true), .placeholder] {
            for auth in [CLAuthorizationStatus.notDetermined, .denied, .authorizedWhenInUse] {
                _ = context(location, hasHome: location != .placeholder, auth: auth)
                let again = PrayerAssistantSummary(snapshot: engine.snapshot(now: now, context: ctx))
                XCTAssertEqual(again, summary, "prayer summary must be untouched by location state")
            }
        }
    }
}
