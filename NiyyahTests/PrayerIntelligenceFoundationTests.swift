import XCTest
import CoreLocation
@testable import Niyyah

// MARK: - Location isolation

/// Prayer Assistant asking for permission must not move where Rahmah prays.
///
/// The system reports every permission answer through one delegate callback, and that callback used
/// to take a fix and adopt it as Home. These tests pin the decision the callback now makes, without
/// showing a prompt: `applyAuthorizationChange` returns whether the ordinary flow should take a fix,
/// and `armNearbySearchPermissionRequest` is the part of the nearby prompt that does not touch the
/// system.
///
/// Synchronous on purpose. A `LocationService` also receives a real authorisation callback shortly
/// after it is created, and running to completion before the main actor is free keeps that from
/// interleaving with a test.
@MainActor
final class NearbyPermissionIsolationTests: XCTestCase {

    private var suiteName = ""

    override func setUp() {
        super.setUp()
        suiteName = "NearbyPermissionIsolationTests.\(UUID().uuidString)"
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    private var defaults: UserDefaults { UserDefaults(suiteName: suiteName)! }

    private func makeService() -> LocationService {
        let service = LocationService(defaults: defaults)
        _ = service.applyAuthorizationChange(.notDetermined)
        return service
    }

    func testAnswerToTheNearbyPromptDoesNotAskForAFixThatBecomesHome() {
        let service = makeService()
        XCTAssertTrue(service.armNearbySearchPermissionRequest())

        let takesFix = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertFalse(takesFix, "a fix here would be adopted as Home, replacing a chosen city or ending a trip")
        XCTAssertTrue(service.isAuthorized, "the permission itself is still granted")
    }

    func testAutomaticFixesStayOffAfterANearbyOnlyGrant() {
        let service = makeService()
        service.armNearbySearchPermissionRequest()
        _ = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertTrue(service.isGrantedForNearbySearchOnly)
        XCTAssertFalse(service.automaticFixesPermitted,
                       "launch, foreground and pull-to-refresh all go through startIfAuthorized")
        XCTAssertFalse(service.applyAuthorizationChange(.authorizedWhenInUse),
                       "a repeated authorisation callback must not start the ordinary flow either")
    }

    func testTheNearbyOnlyGrantSurvivesARelaunch() {
        let first = LocationService(defaults: defaults)
        _ = first.applyAuthorizationChange(.notDetermined)
        first.armNearbySearchPermissionRequest()
        _ = first.applyAuthorizationChange(.authorizedWhenInUse)

        let relaunched = LocationService(defaults: defaults)
        XCTAssertTrue(relaunched.isGrantedForNearbySearchOnly)
    }

    func testAnOrdinaryGrantStillTakesAFixAsBefore() {
        let service = makeService()

        XCTAssertTrue(service.applyAuthorizationChange(.authorizedWhenInUse),
                      "onboarding and the location sheet rely on a fix following the prompt")
        XCTAssertFalse(service.isGrantedForNearbySearchOnly)
        XCTAssertTrue(service.automaticFixesPermitted)
    }

    func testRevokingPermissionEndsTheNearbyOnlyGrant() {
        let service = makeService()
        service.armNearbySearchPermissionRequest()
        _ = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertFalse(service.applyAuthorizationChange(.denied))

        XCTAssertFalse(service.isGrantedForNearbySearchOnly)
        XCTAssertFalse(LocationService(defaults: defaults).isGrantedForNearbySearchOnly)
    }

    func testADeniedNearbyPromptDoesNotLeaveTheMarkerArmed() {
        let service = makeService()
        service.armNearbySearchPermissionRequest()
        _ = service.applyAuthorizationChange(.denied)

        // The user later enables location from Settings. That is not an answer to the nearby prompt.
        XCTAssertTrue(service.applyAuthorizationChange(.authorizedWhenInUse))
        XCTAssertFalse(service.isGrantedForNearbySearchOnly)
    }

    func testAnUndeterminedCallbackDoesNotConsumeThePendingMarker() {
        let service = makeService()
        service.armNearbySearchPermissionRequest()

        // iOS reports the current, unchanged status when a delegate attaches.
        XCTAssertFalse(service.applyAuthorizationChange(.notDetermined))

        XCTAssertFalse(service.applyAuthorizationChange(.authorizedWhenInUse),
                       "the real answer still belongs to the nearby prompt")
        XCTAssertTrue(service.isGrantedForNearbySearchOnly)
    }

    func testThereIsNothingToArmOnceTheQuestionHasBeenAnswered() {
        let service = makeService()
        _ = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertFalse(service.armNearbySearchPermissionRequest(),
                       "iOS will not ask again, so no later answer should be treated as this prompt's")
        XCTAssertFalse(service.isGrantedForNearbySearchOnly)
    }
}

// MARK: - Freshness

final class NearbySearchFreshnessRuleTests: XCTestCase {

    private let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    private var provenance: SearchProvenance { SearchProvenance(origin: origin, obtainedAt: start) }

    /// A point roughly `meters` north of the origin. A degree of latitude is about 111.2 km.
    private func north(by meters: Double) -> Coordinates {
        Coordinates(latitude: origin.latitude + meters / 111_200, longitude: origin.longitude)
    }

    func testResultsAreTrustedWhileRecentAndInPlace() {
        XCTAssertNil(NearbySearchFreshness.expiry(for: provenance, now: start))
        XCTAssertNil(NearbySearchFreshness.expiry(
            for: provenance, now: start.addingTimeInterval(60), currentPosition: north(by: 40)))
    }

    func testTheAgeLimitIsInclusiveAndThenExpires() {
        let limit = NearbySearchFreshness.maximumAge
        XCTAssertNil(NearbySearchFreshness.expiry(for: provenance, now: start.addingTimeInterval(limit)))
        XCTAssertEqual(
            NearbySearchFreshness.expiry(for: provenance, now: start.addingTimeInterval(limit + 1)),
            .elapsedTime
        )
    }

    func testAClockThatWentBackwardsExpiresRatherThanLookingNew() {
        XCTAssertEqual(
            NearbySearchFreshness.expiry(for: provenance, now: start.addingTimeInterval(-10)),
            .elapsedTime
        )
    }

    func testMeaningfulMovementExpiresResultsThatAreStillYoung() {
        let moved = north(by: NearbySearchFreshness.maximumMovementMeters + 100)
        XCTAssertEqual(
            NearbySearchFreshness.expiry(for: provenance, now: start.addingTimeInterval(30), currentPosition: moved),
            .movement
        )
    }

    func testMovementWithinTheThresholdDoesNotExpireResults() {
        let nudged = north(by: NearbySearchFreshness.maximumMovementMeters - 100)
        XCTAssertNil(NearbySearchFreshness.expiry(
            for: provenance, now: start.addingTimeInterval(30), currentPosition: nudged))
    }

    func testNotKnowingWhereThePhoneIsDoesNotCountAsMovement() {
        XCTAssertNil(NearbySearchFreshness.expiry(
            for: provenance, now: start.addingTimeInterval(120), currentPosition: nil))
    }

    func testTheMovementThresholdIsNotTighterThanAnAcceptedFixCanBe() {
        // Otherwise two fixes from the same spot, both admitted by the accuracy rule, could expire
        // results on their own.
        XCTAssertGreaterThan(
            NearbySearchFreshness.maximumMovementMeters,
            TransientCoordinateRequest.maximumHorizontalAccuracy
        )
    }
}

// MARK: - Model: provenance and expiry

private struct FixedSpaceService: PrayerSpaceService {
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] { spaces }
}

private struct RefusingSpaceService: PrayerSpaceService {
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        throw MusallaServiceError.invalidResponse
    }
}

private struct FixedRouting: PrayerSpaceRoutingService {
    var known: [PrayerSpace.ID: PrayerSpaceRoute]
    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] { known }
}

@MainActor
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
private final class PositionProbe {
    var calls = 0
    var result: Result<Coordinates, Error>
    init(_ result: Result<Coordinates, Error>) { self.result = result }
    func position() async throws -> Coordinates {
        calls += 1
        return try result.get()
    }
}

@MainActor
final class NearbyResultFreshnessTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let start = Date(timeIntervalSince1970: 1_750_000_000)
    private let prayerNow = Date(timeIntervalSince1970: 1_750_000_000)

    private func mosque() -> PrayerSpace {
        PrayerSpace(id: "a", name: "Masjid Aysha", kind: .mosque, coordinates: here,
                    straightLineDistanceMeters: 410, source: .openStreetMap)
    }

    private var routes: [PrayerSpace.ID: PrayerSpaceRoute] {
        ["a": PrayerSpaceRoute(prayerSpaceID: "a", walkingDuration: 7 * 60, routeDistanceMeters: 560)]
    }

    private func prayerContext() -> PrayerAssistantSummary {
        let current = PrayerMoment(prayer: .dhuhr, time: prayerNow.addingTimeInterval(-3_600), dayOffset: 0)
        let next = PrayerMoment(prayer: .asr, time: prayerNow.addingTimeInterval(60 * 60), dayOffset: 0)
        return PrayerAssistantSummary(
            snapshot: TimelineSnapshot(now: prayerNow, current: current, next: next,
                                       currentStart: current.time, progress: 0.5)
        )
    }

    private func searched(clock: TestClock) async -> NearbyPrayerSpacesModel {
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(
            coordinate: { self.here },
            service: FixedSpaceService(spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )
        return model
    }

    // MARK: Provenance

    func testASuccessfulSearchKeepsItsOriginAndTime() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)

        XCTAssertEqual(model.provenance, SearchProvenance(origin: here, obtainedAt: start))
        XCTAssertNil(model.expiryNotice)
    }

    func testASearchThatFindsNothingMappedAlsoKeepsItsProvenance() async {
        let clock = TestClock(start)
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(coordinate: { self.here }, service: FixedSpaceService(spaces: []))

        XCTAssertEqual(model.state, .foundNothingMapped)
        XCTAssertEqual(model.provenance?.origin, here)
    }

    func testAFailedSearchLeavesNoProvenanceBehind() async {
        let clock = TestClock(start)
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(coordinate: { self.here }, service: RefusingSpaceService())

        XCTAssertEqual(model.state, .failed(.providerRefused))
        XCTAssertNil(model.provenance)
    }

    // MARK: Time

    func testResultsAndGuidanceAreShownWhileFresh() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge)

        XCTAssertEqual(model.results.count, 1)
        XCTAssertNotNil(model.opportunity(for: prayerContext(), now: prayerNow).facts)
    }

    func testResultsRoutesAndGuidanceStopWhenTheyAreTooOld() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)

        XCTAssertEqual(model.displayState, .idle, "the list goes back to the prompt")
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertEqual(model.expiryNotice, .elapsedTime)
        XCTAssertEqual(model.opportunity(for: prayerContext(), now: prayerNow), .noNearbySpaces,
                       "no walking-time advice from a position the person may have left")
    }

    func testAFoundNothingResultExpiresToo() async {
        let clock = TestClock(start)
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(coordinate: { self.here }, service: FixedSpaceService(spaces: []))
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)

        XCTAssertEqual(model.displayState, .idle)
    }

    func testANewSearchReplacesTheExpiredResultsAndTheirNotice() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 60)
        XCTAssertEqual(model.expiryNotice, .elapsedTime)

        await model.search(
            coordinate: { self.here },
            service: FixedSpaceService(spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )

        XCTAssertEqual(model.results.count, 1)
        XCTAssertNil(model.expiryNotice)
        XCTAssertEqual(model.provenance?.obtainedAt, clock.now)
    }

    // MARK: Movement

    func testMovingAwayDropsResultsRoutesAndGuidance() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(30)
        let farAway = Coordinates(latitude: here.latitude + 0.01, longitude: here.longitude)
        let probe = PositionProbe(.success(farAway))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 1)
        XCTAssertEqual(model.state, .idle)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertNil(model.provenance)
        XCTAssertEqual(model.expiryNotice, .movement)
        XCTAssertEqual(model.opportunity(for: prayerContext(), now: prayerNow), .noNearbySpaces)
    }

    func testStayingPutKeepsTheResults() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(30)
        let nudged = Coordinates(latitude: here.latitude + 0.0005, longitude: here.longitude)
        let probe = PositionProbe(.success(nudged))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(model.results.count, 1)
        XCTAssertNil(model.expiryNotice)
    }

    func testNotBeingAbleToFindThePhoneKeepsTheResultsUntilTheTimeLimit() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(30)
        let probe = PositionProbe(.failure(DeviceLocationError.timedOut))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 1)
        XCTAssertEqual(model.results.count, 1, "no fix is not evidence of movement")
    }

    func testResultsThatAreAlreadyTooOldAreDroppedWithoutAskingForAFix() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)
        let probe = PositionProbe(.success(here))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0, "no reason to use the radio for results already past saving")
        XCTAssertEqual(model.state, .idle)
        XCTAssertEqual(model.expiryNotice, .elapsedTime)
    }

    func testRevalidatingWithNothingHeldNeverReadsTheLocation() async {
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        let probe = PositionProbe(.success(here))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0)
        XCTAssertEqual(model.state, .idle)
    }

    func testResetForgetsEverythingIncludingWhyResultsWereDropped() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)
        await model.revalidate(position: { here })

        model.reset()

        XCTAssertNil(model.provenance)
        XCTAssertNil(model.expiryNotice)
    }
}

// MARK: - Distance wording

final class PrayerSpaceDistanceDescriptionTests: XCTestCase {

    private let space = PrayerSpace(
        id: "a", name: "Masjid Aysha", kind: .mosque,
        coordinates: Coordinates(latitude: 25.2, longitude: 55.27),
        straightLineDistanceMeters: 410, source: .openStreetMap
    )

    func testARoutedWalkReportsTheRoutesOwnDistanceNotTheStraightLineOne() {
        let route = PrayerSpaceRoute(prayerSpaceID: "a", walkingDuration: 9 * 60, routeDistanceMeters: 1_240)

        let text = PrayerSpaceDistanceDescription.routed(route)

        XCTAssertTrue(text.contains("1.2km"), text)
        XCTAssertFalse(text.contains("410m"), "straight-line metres must not sit beside a walking time")
        XCTAssertTrue(text.contains("route"), text)
    }

    func testAStraightLineDistanceSaysItIsOne() {
        let text = PrayerSpaceDistanceDescription.straightLine(space)

        XCTAssertTrue(text.contains("410m"), text)
        XCTAssertTrue(text.contains("straight line"), text)
        XCTAssertFalse(text.lowercased().contains("walk"), "it is not a walking distance")
    }

    func testTheTwoDescriptionsAreNeverTheSameSentence() {
        let sameMetres = PrayerSpaceRoute(prayerSpaceID: "a", walkingDuration: 300, routeDistanceMeters: 410)
        XCTAssertNotEqual(
            PrayerSpaceDistanceDescription.routed(sameMetres),
            PrayerSpaceDistanceDescription.straightLine(space)
        )
    }
}

// MARK: - Privacy wording and attribution

final class NearbyPrivacyDisclosureTests: XCTestCase {

    private var allDisclosures: [String] {
        [NearbySearchDisclosure.beforeSearching,
         NearbySearchDisclosure.yourData,
         NearbySearchDisclosure.permissionPrompt]
    }

    func testEveryDisclosureNamesBothServicesThatReceiveCoordinates() {
        for text in allDisclosures {
            XCTAssertTrue(text.contains("Overpass"), text)
            XCTAssertTrue(text.contains("Apple Maps"), text)
        }
    }

    func testNoDisclosureClaimsTheLocationNeverLeavesTheDevice() {
        let banned = ["stays on your device", "never leaves", "never leave", "does not leave",
                      "doesn't leave", "no location leaves"]
        for text in allDisclosures {
            for phrase in banned {
                XCTAssertFalse(text.lowercased().contains(phrase), "\"\(phrase)\" in: \(text)")
            }
        }
    }

    func testNoDisclosureMakesAClaimAboutProviderRetentionOrLinkage() {
        let banned = ["isn't linked", "not linked", "unlinked", "anonymous", "anonymised",
                      "not stored", "isn't stored", "deleted immediately", "discarded", "not retained"]
        for text in allDisclosures {
            for phrase in banned {
                XCTAssertFalse(text.lowercased().contains(phrase), "\"\(phrase)\" in: \(text)")
            }
        }
    }

    func testTheLocationPermissionPromptThatShipsMatchesTheDisclosure() {
        // `project.yml` is the source of the Info.plist string. This catches the two drifting apart,
        // and the old "Your location stays on your device." returning.
        let shipped = Bundle(for: LocationService.self)
            .object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") as? String

        XCTAssertEqual(shipped, NearbySearchDisclosure.permissionPrompt)
        XCTAssertFalse((shipped ?? "").contains("stays on your device"))
    }

    func testOpenStreetMapAttributionLinksToTheCopyrightPage() {
        XCTAssertEqual(
            OpenStreetMapAttribution.copyrightURL.absoluteString,
            "https://www.openstreetmap.org/copyright"
        )
    }
}
