import XCTest
@testable import Niyyah

// MARK: - Stubs

private struct StubSpaceService: PrayerSpaceService {
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] { spaces }
}

private struct StubRoutingService: PrayerSpaceRoutingService {
    var known: [PrayerSpace.ID: PrayerSpaceRoute] = [:]
    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] {
        let asked = Set(spaces.map(\.id))
        return known.filter { asked.contains($0.key) }
    }
}

/// Tests for the *integration*: that the nearby model hands the engine the state the screen is
/// actually showing, and that what comes back is what the screen can render.
///
/// The engine's arithmetic — every margin boundary, the buffer, the clamping — is already pinned in
/// `PrayerOpportunityEngineTests` and is not repeated here. What these cover is the wiring: that the
/// candidates and routes reaching the engine are the ones in `state` and `routes`, that the chosen
/// space is the row the list puts first, and that nothing is fabricated when the engine produced no
/// facts.
@MainActor
final class PrayerAssistantOpportunityTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let anchor = Date(timeIntervalSince1970: 1_750_000_000)

    /// A prayer context with an exact amount of time left. The summary reads `timeUntilNext` straight
    /// off the snapshot, so setting a marker instant is the honest way to control it — no prayer time
    /// is calculated here.
    private func prayerContext(remaining: TimeInterval, tomorrow: Bool = false) -> PrayerAssistantSummary {
        let current = PrayerMoment(prayer: .dhuhr, time: anchor.addingTimeInterval(-3_600), dayOffset: 0)
        let next = PrayerMoment(
            prayer: tomorrow ? .fajr : .maghrib,
            time: anchor.addingTimeInterval(remaining),
            dayOffset: tomorrow ? 1 : 0
        )
        return PrayerAssistantSummary(
            snapshot: TimelineSnapshot(
                now: anchor, current: current, next: next,
                currentStart: current.time, progress: 0.5
            )
        )
    }

    private func space(_ id: String, name: String? = nil, straightLineMeters: Double) -> PrayerSpace {
        PrayerSpace(
            id: id,
            name: name ?? id,
            kind: .mosque,
            coordinates: here,
            straightLineDistanceMeters: straightLineMeters,
            source: .openStreetMap
        )
    }

    private func route(_ id: String, minutes: Double) -> PrayerSpaceRoute {
        PrayerSpaceRoute(prayerSpaceID: id, walkingDuration: minutes * 60, routeDistanceMeters: 500)
    }

    /// Runs a real search through the model, so the state the engine reads is the state the screen
    /// would be showing rather than something assembled for the test.
    private func searched(
        spaces: [PrayerSpace],
        routes: [PrayerSpace.ID: PrayerSpaceRoute]
    ) async -> NearbyPrayerSpacesModel {
        let model = NearbyPrayerSpacesModel()
        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: StubRoutingService(known: routes)
        )
        return model
    }

    // MARK: - 1. Comfortable

    func testAComfortableResultCarriesTheSpaceAndItsWalk() async {
        let model = await searched(
            spaces: [space("a", name: "Al Noor Mosque", straightLineMeters: 380)],
            routes: ["a": route("a", minutes: 7)]
        )

        let opportunity = model.opportunity(for: prayerContext(remaining: 40 * 60), now: anchor)

        guard case .comfortableMargin(let facts) = opportunity else {
            return XCTFail("expected comfortableMargin, got \(opportunity)")
        }
        XCTAssertEqual(facts.space.name, "Al Noor Mosque")
        XCTAssertEqual(facts.walkingMinutes, 7, "the number the row shows, from the same rounding rule")
        XCTAssertTrue(opportunity.fitsBeforeNextMarker)
    }

    // MARK: - 2. Limited

    func testALimitedResultStillNamesTheSpaceAndFits() async {
        let model = await searched(
            spaces: [space("a", name: "Al Noor Mosque", straightLineMeters: 380)],
            routes: ["a": route("a", minutes: 7)]
        )

        let opportunity = model.opportunity(for: prayerContext(remaining: 12 * 60), now: anchor)

        guard case .limitedMargin(let facts) = opportunity else {
            return XCTFail("expected limitedMargin, got \(opportunity)")
        }
        XCTAssertEqual(facts.space.name, "Al Noor Mosque")
        XCTAssertEqual(facts.walkingMinutes, 7)
        XCTAssertTrue(opportunity.fitsBeforeNextMarker, "tight is still reachable")
    }

    // MARK: - 3. Exceeds — with the real walk and the real prayer name

    func testAnExceedingWalkExposesItsOwnDurationAndTheNextPrayer() async {
        // The sentence on screen reads "This is a 46 min walk, which is longer than the time
        // remaining before Maghrib." Both values must come out of the result, not a literal.
        let model = await searched(
            spaces: [space("a", name: "Far Mosque", straightLineMeters: 841)],
            routes: ["a": route("a", minutes: 46)]
        )

        let opportunity = model.opportunity(for: prayerContext(remaining: 20 * 60), now: anchor)

        guard case .walkExceedsRemainingTime(let facts) = opportunity else {
            return XCTFail("expected walkExceedsRemainingTime, got \(opportunity)")
        }
        XCTAssertEqual(facts.walkingMinutes, 46, "the walk in the sentence is the measured one")
        XCTAssertEqual(facts.context.nextMarker.prayer, .maghrib, "and the prayer named is the engine's")
        XCTAssertEqual(facts.space.name, "Far Mosque")
        XCTAssertFalse(opportunity.fitsBeforeNextMarker)
    }

    // MARK: - 4. No route, and no invented time

    func testWithoutARouteThereIsNoWalkingTimeToRenderAnywhere() async {
        let model = await searched(
            spaces: [
                space("near", name: "Nearest Mosque", straightLineMeters: 200),
                space("far", straightLineMeters: 900),
            ],
            routes: [:]
        )

        let opportunity = model.opportunity(for: prayerContext(remaining: 30 * 60), now: anchor)

        guard case .nearbySpaceWithoutRoute(let nearest, let context) = opportunity else {
            return XCTFail("expected nearbySpaceWithoutRoute, got \(opportunity)")
        }
        XCTAssertEqual(nearest.name, "Nearest Mosque")
        XCTAssertNil(opportunity.facts, "no facts means no duration for the view to read")
        XCTAssertEqual(context.remainingTime, 30 * 60, "the timing is still known")
        XCTAssertFalse(
            opportunity.fitsBeforeNextMarker,
            "a missing route is not a claim that it fits, and not a warning that it does not"
        )
    }

    func testAMissingRouteIsNotTreatedAsAMarginState() async {
        // The failure this guards: quietly filing "we could not route this" under tight or exceeds,
        // which would turn an absence of data into an alarm.
        let model = await searched(
            spaces: [space("a", straightLineMeters: 200)],
            routes: [:]
        )
        let opportunity = model.opportunity(for: prayerContext(remaining: 60), now: anchor)

        switch opportunity {
        case .nearbySpaceWithoutRoute:
            break
        case .comfortableMargin, .limitedMargin, .walkExceedsRemainingTime:
            XCTFail("a missing route must not become a margin verdict: \(opportunity)")
        case .noPrayerContext, .noNearbySpaces:
            XCTFail("unexpected \(opportunity)")
        }
    }

    // MARK: - 5. No prayer context

    func testWithoutAPrayerContextNothingIsRecommended() async {
        let model = await searched(
            spaces: [space("a", straightLineMeters: 200)],
            routes: ["a": route("a", minutes: 3)]
        )

        let opportunity = model.opportunity(for: nil, now: anchor)

        XCTAssertEqual(opportunity, .noPrayerContext)
        XCTAssertNil(opportunity.facts)
        XCTAssertNil(opportunity.context)
        XCTAssertFalse(opportunity.fitsBeforeNextMarker)
    }

    // MARK: - 6. The chosen space is the list's first row

    func testTheChosenSpaceIsTheFirstRoutedEntryOfTheExistingDisplayOrder() async {
        // No second ranking rule anywhere: the engine and the list both go through
        // PrayerSpaceRouting.displayOrder, so this equality is structural rather than coincidental.
        let spaces = [
            space("841", straightLineMeters: 841),
            space("959", straightLineMeters: 959),
            space("unrouted", straightLineMeters: 150),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "841": route("841", minutes: 46),
            "959": route("959", minutes: 30),
        ]
        let model = await searched(spaces: spaces, routes: routes)

        let opportunity = model.opportunity(for: prayerContext(remaining: 120 * 60), now: anchor)
        let displayed = PrayerSpaceRouting.displayOrder(model.results, routes: model.routes)

        XCTAssertEqual(opportunity.facts?.space.id, "959", "the shorter walk, not the nearer line")
        XCTAssertEqual(opportunity.facts?.space.id, displayed.first?.id)
    }

    func testTheModelHandsTheEngineTheSpacesItIsShowing() async {
        // `results` must be the same list as `state`, or the engine would be assessing something the
        // user cannot see.
        let spaces = (1...4).map { space("s\($0)", straightLineMeters: Double($0) * 200) }
        let model = await searched(spaces: spaces, routes: ["s2": route("s2", minutes: 5)])

        guard case .results(let shown) = model.state else { return XCTFail("expected results") }
        XCTAssertEqual(model.results.map(\.id), shown.map(\.id))
        XCTAssertEqual(
            model.opportunity(for: prayerContext(remaining: 60 * 60), now: anchor).facts?.space.id,
            "s2"
        )
    }

    // MARK: - 7. After Isha, real engine

    func testAfterIshaTheIntegrationBehavesNormally() async {
        // Rahmah's own engine, Dubai, late evening. Tomorrow's Fajr is hours away, so a seven-minute
        // walk is comfortable — and the remaining time still comes off the summary untouched.
        let engine = NiyyahEngine()
        let sharedContext = SharedPrayerContext(location: .placeholder)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Dubai")!
        var components = DateComponents()
        (components.year, components.month, components.day) = (2026, 7, 20)
        (components.hour, components.minute) = (22, 30)
        let now = calendar.date(from: components)!
        let summary = PrayerAssistantSummary(snapshot: engine.snapshot(now: now, context: sharedContext))

        let model = await searched(
            spaces: [space("a", name: "Al Noor Mosque", straightLineMeters: 380)],
            routes: ["a": route("a", minutes: 7)]
        )

        let opportunity = model.opportunity(for: summary, now: now)

        guard case .comfortableMargin(let facts) = opportunity else {
            return XCTFail("expected comfortableMargin overnight, got \(opportunity)")
        }
        XCTAssertTrue(facts.context.nextIsTomorrow)
        XCTAssertEqual(facts.context.nextMarker.prayer, .fajr)
        XCTAssertEqual(
            facts.context.remainingTime, summary.timeUntilNext, accuracy: 0.001,
            "straight from the prayer engine — not recomputed from `now`"
        )
    }

    // MARK: - 8. The existing screen is unaffected

    func testAssessingChangesNothingAboutTheExistingResults() async {
        // The integration is a read. If assessing could alter state, the list could change under the
        // user because a minute ticked over.
        let spaces = [space("a", straightLineMeters: 200), space("b", straightLineMeters: 600)]
        let model = await searched(spaces: spaces, routes: ["a": route("a", minutes: 4)])

        let stateBefore = model.state
        let routesBefore = model.routes

        _ = model.opportunity(for: prayerContext(remaining: 30 * 60), now: anchor)
        _ = model.opportunity(for: nil, now: anchor)
        _ = model.opportunity(for: prayerContext(remaining: 1), now: anchor)

        XCTAssertEqual(model.state, stateBefore, "results untouched")
        XCTAssertEqual(model.routes, routesBefore, "routes untouched")
    }

    func testTheScreenStillWorksBeforeAnySearchHasRun() async {
        // Idle: nothing searched, so nothing to assess and nothing shown. Not an error state.
        let model = NearbyPrayerSpacesModel()

        XCTAssertEqual(model.state, .idle)
        XCTAssertTrue(model.results.isEmpty)
        XCTAssertEqual(model.opportunity(for: prayerContext(remaining: 30 * 60), now: anchor), .noNearbySpaces)
        XCTAssertEqual(model.opportunity(for: nil, now: anchor), .noPrayerContext)
    }

    func testAFailedSearchProducesNoOpportunity() async {
        // A location failure already has its own wording on screen. The opportunity block must not
        // add a second, competing explanation of the same problem.
        let model = NearbyPrayerSpacesModel()
        await model.search(
            coordinate: { throw DeviceLocationError.timedOut },
            service: StubSpaceService(spaces: [self.space("a", straightLineMeters: 100)]),
            routing: StubRoutingService(known: ["a": self.route("a", minutes: 3)])
        )

        XCTAssertEqual(model.state, .failed(.locationTimedOut))
        XCTAssertEqual(model.opportunity(for: prayerContext(remaining: 30 * 60), now: anchor), .noNearbySpaces)
    }

    func testAnEmptySearchProducesNoOpportunity() async {
        let model = await searched(spaces: [], routes: [:])

        XCTAssertEqual(model.state, .foundNothingMapped)
        XCTAssertEqual(model.opportunity(for: prayerContext(remaining: 30 * 60), now: anchor), .noNearbySpaces)
    }
}
