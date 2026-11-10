import XCTest
import CoreLocation
import Foundation
@testable import Niyyah

// MARK: - Location isolation

/// Prayer Assistant asking for permission must not move where Rahmah prays.
///
/// The system reports every permission answer through one delegate callback, and that callback used
/// to take a fix and adopt it as Home. These tests pin the decision the callback now makes, without
/// showing a prompt: `applyAuthorizationChange` returns whether the ordinary flow should take a fix,
/// and `showPermissionPrompt` is replaced so the request can be observed without a dialog.
///
/// Synchronous on purpose. A `LocationService` also receives a real authorisation callback shortly
/// after it is created, and running to completion before the main actor is free keeps that from
/// interleaving with a test.
@MainActor
final class NearbyPermissionIsolationTests: XCTestCase {

    private let suiteName = "NearbyPermissionIsolationTests.\(UUID().uuidString)"

    override func tearDown() {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    private var defaults: UserDefaults { UserDefaults(suiteName: suiteName)! }

    private var prompts = 0

    private func makeService(status: CLAuthorizationStatus = .notDetermined) -> LocationService {
        let service = LocationService(defaults: defaults)
        _ = service.applyAuthorizationChange(status)
        prompts = 0
        service.showPermissionPrompt = { [unowned self] in self.prompts += 1 }
        return service
    }

    func testTheNearbyPromptScopesLocationBeforeAsking() {
        let service = makeService()

        service.requestPermissionForNearbySearch()

        XCTAssertEqual(prompts, 1, "the system prompt is still shown")
        XCTAssertTrue(service.isScopedToNearbySearch)
    }

    func testAnswerToTheNearbyPromptDoesNotAskForAFixThatBecomesHome() {
        let service = makeService()
        service.requestPermissionForNearbySearch()

        let takesFix = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertFalse(takesFix, "a fix here would be adopted as Home, replacing a chosen city or ending a trip")
        XCTAssertTrue(service.isAuthorized, "the permission itself is still granted")
        XCTAssertFalse(service.automaticFixesPermitted,
                       "launch, foreground and pull-to-refresh all go through startIfAuthorized")
    }

    func testDenyingTheNearbyPromptAndEnablingLocationInSettingsStillTakesNoHomeFix() {
        // The route the screen itself suggests: "Turn location on for Rahmah in Settings."
        let service = makeService()
        service.requestPermissionForNearbySearch()

        XCTAssertFalse(service.applyAuthorizationChange(.denied))
        XCTAssertTrue(service.isScopedToNearbySearch, "denial must not forget what was being asked")

        XCTAssertFalse(service.applyAuthorizationChange(.authorizedWhenInUse),
                       "an answer given in Settings is still an answer about nearby search")
        XCTAssertFalse(service.automaticFixesPermitted)
    }

    func testRevokingAndRegrantingDoesNotTurnANearbyGrantIntoAnOrdinaryOne() {
        let service = makeService()
        service.requestPermissionForNearbySearch()
        _ = service.applyAuthorizationChange(.authorizedWhenInUse)

        XCTAssertFalse(service.applyAuthorizationChange(.denied))
        XCTAssertFalse(service.applyAuthorizationChange(.authorizedWhenInUse))
        XCTAssertFalse(service.automaticFixesPermitted)
    }

    func testSearchingWithoutPermissionScopesLocationToo() {
        // Someone who already denied location elsewhere, then presses "Find places nearby" and
        // follows the instruction to enable it in Settings, has never been asked about prayer times.
        let service = makeService(status: .denied)

        service.scopeForNearbySearchAttempt()

        XCTAssertTrue(service.isScopedToNearbySearch)
        XCTAssertFalse(service.applyAuthorizationChange(.authorizedWhenInUse))
    }

    func testSearchingWhileAlreadyAuthorisedChangesNothing() {
        // Location was set up for prayer times. Using nearby search does not change that.
        let service = makeService(status: .authorizedWhenInUse)

        service.scopeForNearbySearchAttempt()

        XCTAssertFalse(service.isScopedToNearbySearch)
        XCTAssertTrue(service.automaticFixesPermitted)
    }

    func testNearbyScopeSurvivesARelaunch() {
        let first = LocationService(defaults: defaults)
        _ = first.applyAuthorizationChange(.notDetermined)
        first.showPermissionPrompt = {}
        first.requestPermissionForNearbySearch()

        let relaunched = LocationService(defaults: defaults)
        XCTAssertTrue(relaunched.isScopedToNearbySearch)
        XCTAssertFalse(relaunched.applyAuthorizationChange(.authorizedWhenInUse))
    }

    func testAnExplicitOrdinaryRequestEndsTheScope() {
        let service = makeService()
        service.requestPermissionForNearbySearch()
        _ = service.applyAuthorizationChange(.denied)

        // "Turn on location" on the Times & location sheet: the user is saying prayer times should
        // follow where they are.
        service.requestPermission()

        XCTAssertFalse(service.isScopedToNearbySearch)
        XCTAssertTrue(service.applyAuthorizationChange(.authorizedWhenInUse))
        XCTAssertFalse(LocationService(defaults: defaults).isScopedToNearbySearch)
    }

    func testAnOrdinaryGrantStillTakesAFixAsBefore() {
        let service = makeService()
        service.requestPermission()

        XCTAssertEqual(prompts, 1)
        XCTAssertTrue(service.applyAuthorizationChange(.authorizedWhenInUse),
                      "onboarding and the location sheet rely on a fix following the prompt")
        XCTAssertFalse(service.isScopedToNearbySearch)
        XCTAssertTrue(service.automaticFixesPermitted)
    }

    func testNoPromptIsShownOnceTheQuestionHasBeenAnswered() {
        let service = makeService(status: .denied)

        service.requestPermissionForNearbySearch()

        XCTAssertEqual(prompts, 0, "iOS will not ask twice")
        XCTAssertTrue(service.isScopedToNearbySearch)
    }
}

// MARK: - Today's permission failure

final class NearbyFailureActionTests: XCTestCase {

    func testAPermissionFailureOffersToAskWhenAskingIsStillPossible() {
        XCTAssertEqual(
            NearbyPrayerSpacesModel.Failure.permissionNotGranted.action(authorization: .notDetermined),
            .requestPermission
        )
    }

    func testAPermissionFailureAfterRefusalSendsThePersonToPrayerAssistant() {
        for status in [CLAuthorizationStatus.denied, .restricted] {
            XCTAssertEqual(
                NearbyPrayerSpacesModel.Failure.permissionNotGranted.action(authorization: status),
                .openPrayerAssistant,
                "asking again would do nothing, and \"Try again\" would repeat the failure"
            )
        }
    }

    func testOncePermissionIsGrantedTheOfferIsToSearchAgain() {
        for status in [CLAuthorizationStatus.authorizedWhenInUse, .authorizedAlways] {
            XCTAssertEqual(
                NearbyPrayerSpacesModel.Failure.permissionNotGranted.action(authorization: status),
                .searchAgain
            )
        }
    }

    func testEveryOtherFailureJustOffersToSearchAgain() {
        let others: [NearbyPrayerSpacesModel.Failure] = [
            .locationUnavailable, .locationTimedOut, .providerRefused, .providerUnexpectedData, .providerFailed,
        ]
        for failure in others {
            for status in [CLAuthorizationStatus.notDetermined, .denied, .authorizedWhenInUse] {
                XCTAssertEqual(failure.action(authorization: status), .searchAgain)
            }
        }
    }
}

// MARK: - Freshness

final class NearbySearchFreshnessRuleTests: XCTestCase {

    private let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    private func provenance(accuracy: Double = 20) -> SearchProvenance {
        SearchProvenance(origin: origin, originAccuracy: accuracy, obtainedAt: start)
    }

    /// A fix whose centre is `meters` due north of the origin, measured with the same distance
    /// function the rule uses rather than assumed from degrees.
    private func fix(north meters: Double, accuracy: Double = 20) -> DeviceFix {
        var offset = meters / 111_000
        let first = PrayerSpace.straightLineDistanceMeters(
            from: origin, to: Coordinates(latitude: origin.latitude + offset, longitude: origin.longitude))
        offset *= meters / first
        return DeviceFix(
            coordinates: Coordinates(latitude: origin.latitude + offset, longitude: origin.longitude),
            horizontalAccuracy: accuracy
        )
    }

    private func expiry(_ p: SearchProvenance, after seconds: TimeInterval = 30, at fix: DeviceFix?) -> ResultExpiry? {
        NearbySearchFreshness.expiry(for: p, now: start.addingTimeInterval(seconds), currentFix: fix)
    }

    func testResultsAreTrustedWhileRecentAndInPlace() {
        XCTAssertNil(NearbySearchFreshness.expiry(for: provenance(), now: start))
        XCTAssertNil(expiry(provenance(), at: fix(north: 40)))
    }

    func testTheAgeLimitIsInclusiveAndThenExpires() {
        let limit = NearbySearchFreshness.maximumAge
        XCTAssertNil(NearbySearchFreshness.expiry(for: provenance(), now: start.addingTimeInterval(limit)))
        XCTAssertEqual(
            NearbySearchFreshness.expiry(for: provenance(), now: start.addingTimeInterval(limit + 1)),
            .elapsedTime
        )
    }

    func testAClockThatWentBackwardsExpiresRatherThanLookingNew() {
        XCTAssertEqual(
            NearbySearchFreshness.expiry(for: provenance(), now: start.addingTimeInterval(-10)),
            .elapsedTime
        )
    }

    func testNotKnowingWhereThePhoneIsDoesNotCountAsMovement() {
        XCTAssertNil(expiry(provenance(), after: 120, at: nil))
    }

    // MARK: Uncertainty-aware movement

    func testTwoPreciseFixesNeedToBeSeparatedByTheMarginPlusBothRadii() {
        // 20 m + 20 m of uncertainty, plus the 200 m margin: 240 m.
        XCTAssertEqual(NearbySearchFreshness.maximumMovementMeters, 200)
        XCTAssertNil(expiry(provenance(accuracy: 20), at: fix(north: 235, accuracy: 20)))
        XCTAssertEqual(expiry(provenance(accuracy: 20), at: fix(north: 245, accuracy: 20)), .movement)
    }

    func testTwoStationaryFixesWithOverlappingUncertaintyNeverExpireResults() {
        // The case behind the 250 m ceiling: both fixes are accepted, the phone has not moved, and
        // the centres still land 450 m apart. The 250 m regions overlap, so this is not movement.
        let stationary = provenance(accuracy: 250)
        XCTAssertNil(expiry(stationary, at: fix(north: 450, accuracy: 250)))
        XCTAssertNil(expiry(stationary, at: fix(north: 500, accuracy: 250)),
                     "touching regions are still overlapping")
    }

    func testSeparatedCentresAreStillNotMovementUntilTheMarginClearsTheUncertainty() {
        let uncertain = provenance(accuracy: 250)
        // Regions no longer overlap at 600 m, but the margin has not been cleared: 250 + 250 + 200.
        XCTAssertNil(expiry(uncertain, at: fix(north: 600, accuracy: 250)))
        XCTAssertNil(expiry(uncertain, at: fix(north: 695, accuracy: 250)))
        XCTAssertEqual(expiry(uncertain, at: fix(north: 705, accuracy: 250)), .movement)
    }

    func testAnImpreciseFixOnEitherEndWidensTheBand() {
        XCTAssertNil(expiry(provenance(accuracy: 20), at: fix(north: 400, accuracy: 250)),
                     "20 + 250 + 200 = 470")
        XCTAssertEqual(expiry(provenance(accuracy: 20), at: fix(north: 480, accuracy: 250)), .movement)
        XCTAssertNil(expiry(provenance(accuracy: 250), at: fix(north: 400, accuracy: 20)))
    }

    func testAnUnusableAccuracyIsReadAsTheWorstAnAcceptedFixCanBe() {
        // 250 (assumed) + 0 + 200 = 450.
        XCTAssertNil(expiry(provenance(accuracy: -1), at: fix(north: 440, accuracy: 0)))
        XCTAssertEqual(expiry(provenance(accuracy: -1), at: fix(north: 460, accuracy: 0)), .movement)
        XCTAssertNil(expiry(provenance(accuracy: .nan), at: fix(north: 440, accuracy: 0)))
    }

    func testAMoveOfAKilometreIsMovementWhateverTheAccuracy() {
        XCTAssertEqual(expiry(provenance(accuracy: 250), at: fix(north: 1_000, accuracy: 250)), .movement)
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

/// Answers each position request from a queue, then keeps repeating the last answer.
@MainActor
private final class PositionProbe {
    var calls = 0
    private var answers: [Result<DeviceFix, Error>]
    init(_ answers: Result<DeviceFix, Error>...) { self.answers = answers }
    func position() async throws -> DeviceFix {
        calls += 1
        let answer = answers.count > 1 ? answers.removeFirst() : answers[0]
        return try answer.get()
    }
}

@MainActor
private final class FeatureSwitch {
    var isOn = true
}

private struct TogglingSettingService: PrayerSpaceService {
    let settings: SettingsStore
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        await MainActor.run {
            settings.prayerIntelligencePreferences.isEnabled = false
            settings.prayerIntelligencePreferences.isEnabled = true
        }
        return spaces
    }
}

private struct SwitchingOffService: PrayerSpaceService {
    let featureSwitch: FeatureSwitch
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        await MainActor.run { featureSwitch.isOn = false }
        return spaces
    }
}

@MainActor
final class NearbyResultFreshnessTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let start = Date(timeIntervalSince1970: 1_750_000_000)
    private let prayerNow = Date(timeIntervalSince1970: 1_750_000_000)

    private func fix(latitudeOffset: Double = 0, accuracy: Double = 20) -> DeviceFix {
        DeviceFix(
            coordinates: Coordinates(latitude: here.latitude + latitudeOffset, longitude: here.longitude),
            horizontalAccuracy: accuracy
        )
    }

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

    private func searched(clock: TestClock, accuracy: Double = 20) async -> NearbyPrayerSpacesModel {
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(
            fix: { self.fix(accuracy: accuracy) },
            service: FixedSpaceService(spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )
        return model
    }

    // MARK: Provenance

    func testASuccessfulSearchKeepsItsOriginAccuracyAndTime() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock, accuracy: 35)

        XCTAssertEqual(model.provenance, SearchProvenance(origin: here, originAccuracy: 35, obtainedAt: start))
        XCTAssertNil(model.expiryNotice)
    }

    func testASourceThatSuppliesNoAccuracyIsAssumedToBeTheWorstAcceptedOne() async {
        let clock = TestClock(start)
        let model = NearbyPrayerSpacesModel(clock: { clock.now })
        await model.search(coordinate: { self.here }, service: FixedSpaceService(spaces: [mosque()]))

        XCTAssertEqual(model.provenance?.originAccuracy, TransientCoordinateRequest.maximumHorizontalAccuracy)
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
            fix: { self.fix() },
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
        let probe = PositionProbe(.success(fix(latitudeOffset: 0.01)))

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
        let probe = PositionProbe(.success(fix(latitudeOffset: 0.0005)))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(model.results.count, 1)
        XCTAssertNil(model.expiryNotice)
    }

    func testTwoImpreciseFixesFromTheSameSpotDoNotExpireResults() async {
        // Origin and revalidation fix both at the 250 m ceiling, centres about 440 m apart: the
        // regions overlap, so the phone may well not have moved.
        let clock = TestClock(start)
        let model = await searched(clock: clock, accuracy: 250)
        clock.now = start.addingTimeInterval(30)
        let probe = PositionProbe(.success(fix(latitudeOffset: 0.004, accuracy: 250)))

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
        let probe = PositionProbe(.success(fix()))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0, "no reason to use the radio for results already past saving")
        XCTAssertEqual(model.state, .idle)
        XCTAssertEqual(model.expiryNotice, .elapsedTime)
    }

    func testRevalidatingWithNothingHeldNeverReadsTheLocation() async {
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        let probe = PositionProbe(.success(fix()))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0)
        XCTAssertEqual(model.state, .idle)
    }

    func testResetForgetsEverythingIncludingWhyResultsWereDropped() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)
        await model.revalidate(position: { fix() })

        model.reset()

        XCTAssertNil(model.provenance)
        XCTAssertNil(model.expiryNotice)
    }

    // MARK: Movement while a screen stays open

    func testMovementWhileTheScreenStaysOpenExpiresResultsWithoutAnyLifecycleEvent() async {
        // Today stays on screen throughout: no foreground transition, no navigation. The monitor
        // that Today's `.task` runs sees the person still there, then driving away, and drops the
        // results on its own.
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(60)
        let probe = PositionProbe(
            .success(fix(latitudeOffset: 0.0001)),
            .success(fix(latitudeOffset: 0.0001)),
            .success(fix(latitudeOffset: 0.05))
        )

        await model.monitorMovement(every: .milliseconds(5), position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 3, "checked immediately, then again each interval")
        XCTAssertEqual(model.displayState, .idle)
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertEqual(model.expiryNotice, .movement)
        XCTAssertEqual(model.opportunity(for: prayerContext(), now: prayerNow), .noNearbySpaces)
    }

    func testTheMonitorReturnsAtOnceWhenThereAreNoResultsToProtect() async {
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        let probe = PositionProbe(.success(fix()))

        await model.monitorMovement(every: .milliseconds(5), position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0)
    }

    func testTheMonitorStopsWhenItsScreenGoesAway() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        let probe = PositionProbe(.success(fix()))

        let monitor = Task { @MainActor in
            await model.monitorMovement(every: .seconds(3_600), position: { try await probe.position() })
        }
        await Task.yield()
        monitor.cancel()
        await monitor.value

        XCTAssertEqual(model.results.count, 1, "cancelling leaves the results as they were")
    }

    func testTheMonitorEndsWhenTheResultsExpireByTime() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        clock.now = start.addingTimeInterval(NearbySearchFreshness.maximumAge + 1)
        let probe = PositionProbe(.success(fix()))

        await model.monitorMovement(every: .milliseconds(5), position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0)
        XCTAssertEqual(model.expiryNotice, .elapsedTime)
    }

    // MARK: Feature switched off

    func testSwitchingTheFeatureOffEndsMonitoringWithoutReadingThePosition() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        let featureSwitch = FeatureSwitch()
        model.isFeatureEnabled = { featureSwitch.isOn }
        let probe = PositionProbe(.success(fix()))
        featureSwitch.isOn = false

        await model.monitorMovement(every: .milliseconds(5), position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0, "a disabled feature must not ask where the phone is")
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertNil(model.provenance)
        XCTAssertEqual(model.state, .idle)
    }

    func testSwitchingTheFeatureOffDuringMonitoringStopsTheNextRead() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        let featureSwitch = FeatureSwitch()
        model.isFeatureEnabled = { featureSwitch.isOn }
        let probe = PositionProbe(.success(fix(latitudeOffset: 0.0001)))

        let monitor = Task { @MainActor in
            await model.monitorMovement(every: .milliseconds(20), position: { try await probe.position() })
        }
        while probe.calls == 0 { await Task.yield() }
        featureSwitch.isOn = false
        await monitor.value

        let readsBeforeSwitchOff = probe.calls
        XCTAssertGreaterThanOrEqual(readsBeforeSwitchOff, 1)
        try? await Task.sleep(for: .milliseconds(60))
        XCTAssertEqual(probe.calls, readsBeforeSwitchOff, "no reads after the feature was switched off")
        XCTAssertEqual(model.state, .idle)
    }

    func testForegroundRevalidationWhileDisabledReadsNoPositionAndDropsResults() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        let featureSwitch = FeatureSwitch()
        model.isFeatureEnabled = { featureSwitch.isOn }
        featureSwitch.isOn = false
        let probe = PositionProbe(.success(fix()))

        await model.revalidate(position: { try await probe.position() })

        XCTAssertEqual(probe.calls, 0)
        XCTAssertEqual(model.state, .idle)
    }

    func testResultsAreNotShownWhileDisabledAndDoNotComeBackStale() async {
        let clock = TestClock(start)
        let model = await searched(clock: clock)
        let featureSwitch = FeatureSwitch()
        model.isFeatureEnabled = { featureSwitch.isOn }
        XCTAssertEqual(model.results.count, 1)

        featureSwitch.isOn = false
        XCTAssertEqual(model.displayState, .idle)
        XCTAssertEqual(model.opportunity(for: prayerContext(), now: prayerNow), .noNearbySpaces)

        await model.revalidate(position: { self.fix() })
        featureSwitch.isOn = true
        XCTAssertEqual(model.displayState, .idle, "turning it back on starts from a clean slate")
    }

    func testASearchWhileDisabledNeitherAsksForALocationNorCallsTheProvider() async {
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        model.isFeatureEnabled = { false }
        var locationRequests = 0

        await model.search(
            fix: { locationRequests += 1; return self.fix() },
            service: FixedSpaceService(spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )

        XCTAssertEqual(locationRequests, 0)
        XCTAssertEqual(model.state, .idle)
    }

    func testSwitchingTheFeatureOffMidSearchLeavesNoResultsBehind() async {
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        let featureSwitch = FeatureSwitch()
        model.isFeatureEnabled = { featureSwitch.isOn }

        await model.search(
            fix: { self.fix() },
            service: SwitchingOffService(featureSwitch: featureSwitch, spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )

        XCTAssertEqual(model.state, .idle)
        XCTAssertNil(model.provenance)
        XCTAssertTrue(model.routes.isEmpty)
    }

    // MARK: Feature switched off and on again, through the app's own wiring

    private func connectedSettings() -> (SettingsStore, String) {
        let suite = "NearbyFeatureToggle.\(UUID().uuidString)"
        return (SettingsStore(defaults: UserDefaults(suiteName: suite)!), suite)
    }

    func testOffThenOnWithNothingRunningInBetweenCannotBringBackEarlierResults() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = await searched(clock: TestClock(start))
        AppModel.connectNearbyFeature(settings: settings, model: model)
        XCTAssertEqual(model.results.count, 1)
        XCTAssertEqual(model.routes.count, 1)
        XCTAssertNotNil(model.provenance)

        // What the toggle on the More tab does. No monitor, revalidation, search or view task runs
        // between the two lines, which is exactly the case the Today tab's task could not cover.
        settings.prayerIntelligencePreferences.isEnabled = false
        XCTAssertEqual(model.state, .idle, "cleared by the switch itself")
        XCTAssertNil(model.provenance)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertFalse(model.isSearching)

        settings.prayerIntelligencePreferences.isEnabled = true
        XCTAssertEqual(model.state, .idle)
        XCTAssertEqual(model.displayState, .idle)
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertNil(model.provenance)
        XCTAssertNil(model.expiryNotice)
        XCTAssertEqual(model.opportunity(for: prayerContext(), now: prayerNow), .noNearbySpaces)

        let probe = PositionProbe(.success(fix()))
        await model.monitorMovement(every: .milliseconds(5), position: { try await probe.position() })
        XCTAssertEqual(probe.calls, 0, "nothing is held, so nothing is monitored")
    }

    func testTheSwitchClearsEvenAFailedSearch() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        AppModel.connectNearbyFeature(settings: settings, model: model)
        await model.search(fix: { throw DeviceLocationError.permissionNotGranted },
                           service: FixedSpaceService(spaces: []))
        XCTAssertEqual(model.state, .failed(.permissionNotGranted))

        settings.prayerIntelligencePreferences.isEnabled = false
        settings.prayerIntelligencePreferences.isEnabled = true

        XCTAssertEqual(model.state, .idle)
    }

    func testSettingTheSwitchToItsCurrentValueClearsNothing() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = await searched(clock: TestClock(start))
        AppModel.connectNearbyFeature(settings: settings, model: model)

        settings.prayerIntelligencePreferences.isEnabled = true

        XCTAssertEqual(model.results.count, 1)
    }

    func testTheWiringConsultsTheRealSettingBeforeSearching() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        AppModel.connectNearbyFeature(settings: settings, model: model)
        settings.prayerIntelligencePreferences.isEnabled = false
        var locationRequests = 0

        await model.search(fix: { locationRequests += 1; return self.fix() },
                           service: FixedSpaceService(spaces: [mosque()]))

        XCTAssertEqual(locationRequests, 0)
        XCTAssertEqual(model.state, .idle)
    }

    func testASearchInFlightAcrossOffAndOnDeliversNothing() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        AppModel.connectNearbyFeature(settings: settings, model: model)

        await model.search(
            fix: { self.fix() },
            service: TogglingSettingService(settings: settings, spaces: [mosque()]),
            routing: FixedRouting(known: routes)
        )

        XCTAssertEqual(model.state, .idle, "the feature was off while this search ran")
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertTrue(model.routes.isEmpty)
        XCTAssertNil(model.provenance)
        XCTAssertFalse(model.isSearching)
    }

    func testANewSearchAfterTheSwitchWorksAndIsNotAffectedByTheAbandonedOne() async {
        let (settings, suite) = connectedSettings()
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let model = NearbyPrayerSpacesModel(clock: { self.start })
        AppModel.connectNearbyFeature(settings: settings, model: model)
        await model.search(fix: { self.fix() },
                           service: TogglingSettingService(settings: settings, spaces: [mosque()]))

        await model.search(fix: { self.fix() }, service: FixedSpaceService(spaces: [mosque()]))

        XCTAssertEqual(model.results.count, 1)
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

    // MARK: Absolute privacy claims

    /// Phrases that claim a flow does not exist when the app has it: GPS coordinates reach Apple's
    /// geocoder, a typed city name reaches it too, and nearby search reaches Overpass and Apple Maps.
    private static let prohibitedAbsolutes = [
        "no location leaves", "location never leaves", "nothing is uploaded", "none of it is uploaded",
        "uploaded anywhere", "collects no personal data", "collects no data", "does not itself collect",
        "no network requests at all", "search for a city instead and no", "no location is sent",
        "nothing leaves your device", "nothing ever leaves", "what we collect nothing",
        "not processing your personal data", "we are not processing", "sends nothing anywhere",
        "no data collected about the child", "data collection: none"
    ]

    /// Lowercased, with markup and punctuation that only formats a document removed, so a claim is
    /// matched however the Markdown or HTML happens to wrap it.
    private static func normalised(_ text: String) -> String {
        let withoutTags = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        return withoutTags.lowercased()
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "[#*|]", with: " ", options: .regularExpression)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private static func repositoryFile(_ path: String) throws -> String {
        guard let text = try? String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8) else {
            throw XCTSkip("\(path) is not readable from the test host")
        }
        return text
    }

    func testInAppPrivacyCopyMakesNoProhibitedAbsoluteClaim() {
        let copy = [PrivacyCopy.storedData, PrivacyCopy.location, PrivacyCopy.onboardingLocation]
            + allDisclosures
        for text in copy {
            let flat = Self.normalised(text)
            for phrase in Self.prohibitedAbsolutes {
                XCTAssertFalse(flat.contains(phrase), "\"\(phrase)\" in: \(text)")
            }
        }
    }

    func testTheInAppLocationCopyStillNamesTheGeocoderAndNearbyServices() {
        XCTAssertTrue(PrivacyCopy.location.contains("geocoding"))
        XCTAssertTrue(PrivacyCopy.onboardingLocation.contains("geocoding"))
        XCTAssertTrue(PrivacyCopy.storedData.contains("send your location"))
    }

    /// Repository files scanned for prohibited absolute claims. Hoisted out of the test below
    /// because the CI gate needs the same list: these are documents a *test* reads, so editing
    /// one can fail the build, and the gate must not treat them as inert documentation.
    static let scannedDocuments = ["README.md", "docs/PRIVACY-POLICY.md",
                                   "docs/rahmah-privacy.html", "docs/PRODUCTION-CHECKLIST.md",
                                   "project.yml"]

    func testPublishedDocumentsMakeNoProhibitedAbsoluteClaim() throws {
        let files = Self.scannedDocuments

        var scanned = 0
        for file in files {
            guard let raw = try? Self.repositoryFile(file) else { continue }
            scanned += 1
            let flat = Self.normalised(raw)
            for phrase in Self.prohibitedAbsolutes {
                XCTAssertFalse(flat.contains(phrase), "\"\(phrase)\" in \(file)")
            }
        }
        if scanned == 0 { throw XCTSkip("Repository documents are not readable from the test host") }
    }

    func testThePublishedPolicyStatesWhatItDoesRatherThanWhatItDoesNot() throws {
        for file in ["docs/PRIVACY-POLICY.md", "docs/rahmah-privacy.html"] {
            let flat = Self.normalised(try Self.repositoryFile(file))
            XCTAssertTrue(flat.contains("what your phone sends elsewhere"), "\(file): names the flows")
            for required in ["overpass", "apple maps", "geocod", "alquran.cloud",
                             "held by them and not by rahmah"] {
                XCTAssertTrue(flat.contains(required), "\(file) must mention \"\(required)\"")
            }
        }
    }

    func testTheAppStorePrivacyDeclarationAndTheDocumentsAgree() throws {
        let manifest = try Self.repositoryFile("Niyyah/PrivacyInfo.xcprivacy")
        let emptyCollectedList = manifest.range(
            of: "<key>NSPrivacyCollectedDataTypes</key>\\s*<array/>", options: .regularExpression
        ) != nil

        // Both states are checked, because what matters is that the manifest and the documents
        // never disagree — not that the answer is any particular one. Before 5 November 2026 the
        // question was open and this test guarded the pending wording; it now guards the decision,
        // so emptying the array again without restoring that wording fails here rather than ships.
        if emptyCollectedList {
            let checklist = Self.normalised(try Self.repositoryFile("docs/PRODUCTION-CHECKLIST.md"))
            XCTAssertTrue(manifest.contains("PENDING HUMAN DETERMINATION"))
            XCTAssertTrue(checklist.contains("release blocker — privacy determination for coordinates"))
            XCTAssertTrue(checklist.contains("blocking for public release: the privacy determination"))
            XCTAssertTrue(checklist.contains("do not answer \"no data collected\" until"))
            return
        }

        // Declared (A5, 5 November 2026): Precise Location, App Functionality, not linked to
        // identity and never used for tracking. Parsed rather than string-matched, so a malformed
        // manifest fails here instead of at App Review.
        XCTAssertFalse(
            manifest.contains("PENDING HUMAN DETERMINATION"),
            "the manifest declares a data type but still carries the pending wording"
        )

        let parsed = try PropertyListSerialization.propertyList(
            from: Data(manifest.utf8), options: [], format: nil
        ) as? [String: Any]
        let collected = try XCTUnwrap(parsed?["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
        XCTAssertEqual(collected.count, 1, "exactly one declared type was expected")

        let entry = try XCTUnwrap(collected.first)
        XCTAssertEqual(
            entry["NSPrivacyCollectedDataType"] as? String,
            "NSPrivacyCollectedDataTypePreciseLocation"
        )
        XCTAssertEqual(
            entry["NSPrivacyCollectedDataTypePurposes"] as? [String],
            ["NSPrivacyCollectedDataTypePurposeAppFunctionality"]
        )
        // These two are the substance of what the label tells a user, so widening either should
        // take a failing test and a deliberate decision rather than a quiet edit.
        XCTAssertEqual(entry["NSPrivacyCollectedDataTypeLinked"] as? Bool, false)
        XCTAssertEqual(entry["NSPrivacyCollectedDataTypeTracking"] as? Bool, false)
        XCTAssertEqual(parsed?["NSPrivacyTracking"] as? Bool, false)

        // The widget extension makes no network requests at all, so it must keep declaring nothing.
        let widget = try Self.repositoryFile("NiyyahWidgets/PrivacyInfo.xcprivacy")
        let widgetParsed = try PropertyListSerialization.propertyList(
            from: Data(widget.utf8), options: [], format: nil
        ) as? [String: Any]
        XCTAssertEqual(
            (widgetParsed?["NSPrivacyCollectedDataTypes"] as? [[String: Any]])?.isEmpty, true,
            "the widget makes no network requests and must declare no collection"
        )
    }

    /// The CI gate skips the macOS build when a push touched documentation only. That is safe
    /// only while no test reads the documentation in question — and several do. If a document
    /// joins `scannedDocuments` without joining the gate's exception list, a change to it would
    /// skip the very build that would have caught the problem. This test is what stops the two
    /// lists drifting apart in silence.
    func testTheCIGateKnowsWhichDocumentsTheTestsRead() throws {
        let workflow = try Self.repositoryFile(".github/workflows/ios-ci.yml")

        // Only the documentation entries matter here. project.yml is neither under docs/ nor a
        // .md file, so the gate already counts it as build-relevant.
        let documents = Self.scannedDocuments.filter { $0.hasSuffix(".md") || $0.hasSuffix(".html") }
        XCTAssertFalse(documents.isEmpty, "the scanned list should contain documents")

        for document in documents {
            XCTAssertTrue(
                workflow.contains(document),
                "\(document) is read by the test suite but is not named in the CI gate's "
                    + "exception list in .github/workflows/ios-ci.yml, so a change to it would "
                    + "skip the macOS build that validates it. Add it to the gate's case arm."
            )
        }
    }

    func testOpenStreetMapAttributionLinksToTheCopyrightPage() {
        XCTAssertEqual(
            OpenStreetMapAttribution.copyrightURL.absoluteString,
            "https://www.openstreetmap.org/copyright"
        )
    }
}
