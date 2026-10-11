import XCTest
@testable import Niyyah

// MARK: - Stubs

/// A routing service that answers from a fixed table and records what it was asked about.
///
/// No MapKit, no network. The recording is what lets a test prove that only the shortlist was
/// routed rather than every result.
private struct FakeRoutingService: PrayerSpaceRoutingService {
    /// Routes this service knows about. Anything not in here is "no route available".
    var known: [PrayerSpace.ID: PrayerSpaceRoute] = [:]

    final class Log: @unchecked Sendable {
        var requestedIDs: [[PrayerSpace.ID]] = []
        var origins: [Coordinates] = []
    }
    var log = Log()

    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] {
        log.requestedIDs.append(spaces.map(\.id))
        log.origins.append(origin)
        let asked = Set(spaces.map(\.id))
        return known.filter { asked.contains($0.key) }
    }
}

private struct StubSpaceService: PrayerSpaceService {
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        spaces
    }
}

private func space(
    _ id: String,
    name: String? = nil,
    kind: PrayerSpace.Kind = .mosque,
    straightLineMeters: Double
) -> PrayerSpace {
    PrayerSpace(
        id: id,
        name: name ?? id,
        kind: kind,
        coordinates: Coordinates(latitude: 25.1972, longitude: 55.2744),
        straightLineDistanceMeters: straightLineMeters,
        source: .openStreetMap
    )
}

private func route(_ id: String, minutes: Double, routeMeters: Double) -> PrayerSpaceRoute {
    PrayerSpaceRoute(
        prayerSpaceID: id,
        walkingDuration: minutes * 60,
        routeDistanceMeters: routeMeters
    )
}

// MARK: - Shortlisting

/// Which candidates are worth a routing request.
final class PrayerSpaceRoutingShortlistTests: XCTestCase {

    func testShortlistTakesTheNearestFewByStraightLine() {
        let spaces = (1...9).map { space("s\($0)", straightLineMeters: Double($0) * 100) }
        let shortlist = PrayerSpaceRouting.shortlist(spaces)

        XCTAssertEqual(shortlist.count, PrayerSpaceRouting.shortlistLimit)
        XCTAssertEqual(shortlist.map(\.id), ["s1", "s2", "s3", "s4", "s5"])
    }

    func testShortlistSortsBeforeTruncating() {
        // The provider's order must not decide which candidates get routed. Nearest entry last.
        let spaces = [
            space("far", straightLineMeters: 2800),
            space("mid", straightLineMeters: 900),
            space("near", straightLineMeters: 120),
        ]
        XCTAssertEqual(PrayerSpaceRouting.shortlist(spaces, limit: 2).map(\.id), ["near", "mid"])
    }

    func testShortlistHandlesFewerCandidatesThanTheLimit() {
        let spaces = [space("only", straightLineMeters: 50)]
        XCTAssertEqual(PrayerSpaceRouting.shortlist(spaces).map(\.id), ["only"])
        XCTAssertTrue(PrayerSpaceRouting.shortlist([]).isEmpty)
    }

    func testShortlistWithNoRoomReturnsNothing() {
        let spaces = [space("a", straightLineMeters: 10)]
        XCTAssertTrue(PrayerSpaceRouting.shortlist(spaces, limit: 0).isEmpty)
        XCTAssertTrue(PrayerSpaceRouting.shortlist(spaces, limit: -1).isEmpty)
    }
}

// MARK: - The route value

final class PrayerSpaceRouteTests: XCTestCase {

    func testWalkingMinutesRoundUpAndNeverFallBelowOne() {
        // Rounded up because being late to a prayer is the error that matters, and never zero
        // because "0 min walk" tells a person nothing.
        let cases: [(TimeInterval, Int)] = [
            (0, 1), (30, 1), (60, 1), (61, 2), (90, 2), (480, 8), (481, 9), (1_800, 30),
        ]
        for (seconds, expected) in cases {
            let r = PrayerSpaceRoute(prayerSpaceID: "x", walkingDuration: seconds, routeDistanceMeters: 0)
            XCTAssertEqual(r.walkingMinutes, expected, "\(seconds)s")
        }
    }

    func testRouteDistanceIsFormattedLikeEveryOtherDistance() {
        XCTAssertEqual(route("x", minutes: 5, routeMeters: 640).routeDistanceText, "640m")
        XCTAssertEqual(route("x", minutes: 5, routeMeters: 1_400).routeDistanceText, "1.4km")
    }
}

// MARK: - Routing inside a search

@MainActor
final class NearbyPrayerSpacesRoutingTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)

    func testASuccessfulRouteIsExposedForItsSpace() async {
        let spaces = [space("a", name: "Al Noor Mosque", straightLineMeters: 620)]
        let routing = FakeRoutingService(known: ["a": route("a", minutes: 8, routeMeters: 700)])
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: routing
        )

        XCTAssertEqual(model.state, .results(spaces))
        XCTAssertEqual(model.route(for: spaces[0])?.walkingMinutes, 8)
        XCTAssertEqual(model.route(for: spaces[0])?.routeDistanceMeters, 700)
    }

    func testASpaceWithNoRouteIsStillShownAndSimplyHasNoTime() async {
        // The rule the milestone turns on: a route that cannot be calculated costs the walking time,
        // never the prayer space.
        let spaces = [space("a", straightLineMeters: 410)]
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: FakeRoutingService(known: [:])
        )

        XCTAssertEqual(model.state, .results(spaces), "the result survives")
        XCTAssertNil(model.route(for: spaces[0]), "and carries no invented walking time")
    }

    func testPartialRoutingKeepsEveryResultUsable() async {
        let spaces = [
            space("a", straightLineMeters: 100),
            space("b", straightLineMeters: 200),
            space("c", straightLineMeters: 300),
        ]
        let routing = FakeRoutingService(known: ["b": route("b", minutes: 4, routeMeters: 250)])
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: routing
        )

        XCTAssertEqual(model.state, .results(spaces), "all three still listed")
        XCTAssertNil(model.route(for: spaces[0]))
        XCTAssertEqual(model.route(for: spaces[1])?.walkingMinutes, 4)
        XCTAssertNil(model.route(for: spaces[2]))
    }

    func testWalkingDataNeverOverwritesStraightLineDistance() async {
        // The two measurements are different and both are shown. A 410 m straight line that is a
        // 1.4 km walk must keep saying 410 m away.
        let spaces = [space("a", straightLineMeters: 410)]
        let routing = FakeRoutingService(known: ["a": route("a", minutes: 18, routeMeters: 1_400)])
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: routing
        )

        guard case .results(let shown) = model.state else { return XCTFail("expected results") }
        XCTAssertEqual(shown[0].straightLineDistanceMeters, 410, "untouched by routing")
        XCTAssertEqual(shown[0].distanceText, "410m")
        XCTAssertEqual(model.route(for: shown[0])?.routeDistanceMeters, 1_400, "kept separately")
    }

    func testWalkingTimeCanContradictStraightLineOrder() async {
        // Why routing exists at all. The nearer place in a straight line is the longer walk, because
        // something is in the way.
        let nearer = space("nearer", name: "Another Mosque", straightLineMeters: 410)
        let farther = space("farther", name: "Al Noor Mosque", straightLineMeters: 620)
        let routing = FakeRoutingService(known: [
            "nearer": route("nearer", minutes: 11, routeMeters: 900),
            "farther": route("farther", minutes: 8, routeMeters: 660),
        ])
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: [nearer, farther]),
            routing: routing
        )

        XCTAssertLessThan(nearer.straightLineDistanceMeters, farther.straightLineDistanceMeters)
        XCTAssertGreaterThan(
            model.route(for: nearer)!.walkingMinutes,
            model.route(for: farther)!.walkingMinutes,
            "the closer place is the longer walk — and the list still shows both, unranked"
        )
    }

    func testOnlyTheShortlistIsRouted() async {
        // Each route is a separate call to Apple's service. Nine results must not mean nine calls.
        let spaces = (1...9).map { space("s\($0)", straightLineMeters: Double($0) * 100) }
        let routing = FakeRoutingService()
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: routing
        )

        XCTAssertEqual(routing.log.requestedIDs.count, 1, "one routing pass")
        XCTAssertEqual(routing.log.requestedIDs[0], ["s1", "s2", "s3", "s4", "s5"])
        XCTAssertEqual(routing.log.origins, [here], "routed from the phone's own position")
    }

    func testNoRoutingServiceStillProducesResults() async {
        let spaces = [space("a", straightLineMeters: 100)]
        let model = NearbyPrayerSpacesModel()

        await model.search(coordinate: { self.here }, service: StubSpaceService(spaces: spaces))

        XCTAssertEqual(model.state, .results(spaces))
        XCTAssertTrue(model.routes.isEmpty)
    }

    func testNothingIsRoutedWhenNothingWasFound() async {
        let routing = FakeRoutingService()
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: []),
            routing: routing
        )

        XCTAssertEqual(model.state, .foundNothingMapped)
        XCTAssertTrue(routing.log.requestedIDs.isEmpty, "no point routing to nowhere")
    }

    func testStaleRoutesAreClearedWhenANewSearchStarts() async {
        // A route is only true from the position it was calculated at. Carrying one into a search
        // from somewhere else would show a walking time from where the person used to be.
        let first = [space("a", straightLineMeters: 100)]
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: first),
            routing: FakeRoutingService(known: ["a": route("a", minutes: 3, routeMeters: 120)])
        )
        XCTAssertNotNil(model.route(for: first[0]))

        let second = [space("b", straightLineMeters: 900)]
        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: second),
            routing: FakeRoutingService(known: [:])
        )

        XCTAssertNil(model.routes["a"], "the previous search's route is gone")
        XCTAssertTrue(model.routes.isEmpty)
    }

    func testTheListIsShownInWalkingOrderOnceRoutesArrive() async {
        // End to end through the model, using the real device measurements: the row a person sees
        // first is the one they can actually reach first.
        let nearer = space("841", straightLineMeters: 841)
        let farther = space("959", straightLineMeters: 959)
        let routing = FakeRoutingService(known: [
            "841": route("841", minutes: 46, routeMeters: 3_400),
            "959": route("959", minutes: 30, routeMeters: 2_200),
        ])
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: [nearer, farther]),
            routing: routing
        )

        guard case .results(let results) = model.state else { return XCTFail("expected results") }
        XCTAssertEqual(results.map(\.id), ["841", "959"], "state keeps the provider's order")
        XCTAssertEqual(
            PrayerSpaceRouting.displayOrder(results, routes: model.routes).map(\.id),
            ["959", "841"],
            "but the screen shows the 30-minute walk above the 46-minute one"
        )
    }

    func testResetClearsRoutesAlongWithState() async {
        let spaces = [space("a", straightLineMeters: 100)]
        let model = NearbyPrayerSpacesModel()

        await model.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: FakeRoutingService(known: ["a": route("a", minutes: 2, routeMeters: 90)])
        )
        XCTAssertFalse(model.routes.isEmpty)

        model.reset()
        XCTAssertEqual(model.state, .idle)
        XCTAssertTrue(model.routes.isEmpty)
    }
}

// MARK: - Display ordering

/// How results are ordered on screen once walking times are known.
///
/// The fixtures are the real numbers from a device in Dubai: 380 m was a 7-minute walk, 841 m was
/// 46 minutes and 959 m was 30. Straight-line order gets the last two the wrong way round.
final class PrayerSpaceDisplayOrderTests: XCTestCase {

    func testRoutedResultsAreOrderedByWalkingDuration() {
        let spaces = [
            space("841", straightLineMeters: 841),
            space("380", straightLineMeters: 380),
            space("959", straightLineMeters: 959),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "841": route("841", minutes: 46, routeMeters: 3_400),
            "380": route("380", minutes: 7, routeMeters: 420),
            "959": route("959", minutes: 30, routeMeters: 2_200),
        ]
        XCTAssertEqual(
            PrayerSpaceRouting.displayOrder(spaces, routes: routes).map(\.id),
            ["380", "959", "841"]
        )
    }

    func testTheFartherPlacePrecedesTheNearerOneWhenItIsAShorterWalk() {
        // The specific case the field test found, isolated.
        let spaces = [
            space("841", straightLineMeters: 841),
            space("959", straightLineMeters: 959),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "841": route("841", minutes: 46, routeMeters: 3_400),
            "959": route("959", minutes: 30, routeMeters: 2_200),
        ]
        let ordered = PrayerSpaceRouting.displayOrder(spaces, routes: routes)
        XCTAssertEqual(ordered.map(\.id), ["959", "841"])
        XCTAssertGreaterThan(
            ordered[0].straightLineDistanceMeters,
            ordered[1].straightLineDistanceMeters,
            "the first row is the further away of the two, and that is correct"
        )
    }

    func testUnroutedSpacesAreKeptAfterRoutedOnesInTheirOriginalOrder() {
        // A route Apple declined must not cost the prayer space, and must not scramble the rest.
        let spaces = [
            space("near-unrouted", straightLineMeters: 150),
            space("routed-slow", straightLineMeters: 400),
            space("mid-unrouted", straightLineMeters: 700),
            space("routed-fast", straightLineMeters: 1_200),
            space("far-unrouted", straightLineMeters: 2_000),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "routed-slow": route("routed-slow", minutes: 20, routeMeters: 1_500),
            "routed-fast": route("routed-fast", minutes: 9, routeMeters: 1_300),
        ]
        XCTAssertEqual(
            PrayerSpaceRouting.displayOrder(spaces, routes: routes).map(\.id),
            ["routed-fast", "routed-slow", "near-unrouted", "mid-unrouted", "far-unrouted"],
            "routed by walk time, then the rest still nearest-first"
        )
    }

    func testNoRoutesMeansTheOrderIsLeftExactlyAsItArrived() {
        let spaces = [
            space("a", straightLineMeters: 100),
            space("b", straightLineMeters: 200),
            space("c", straightLineMeters: 300),
        ]
        XCTAssertEqual(PrayerSpaceRouting.displayOrder(spaces, routes: [:]).map(\.id), ["a", "b", "c"])
        XCTAssertTrue(PrayerSpaceRouting.displayOrder([], routes: [:]).isEmpty)
    }

    func testEqualWalkingTimesFallBackToStraightLineDistance() {
        // Deterministic rather than whatever order the dictionary happened to yield.
        let spaces = [
            space("far", straightLineMeters: 900),
            space("near", straightLineMeters: 300),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "far": route("far", minutes: 10, routeMeters: 1_000),
            "near": route("near", minutes: 10, routeMeters: 400),
        ]
        XCTAssertEqual(PrayerSpaceRouting.displayOrder(spaces, routes: routes).map(\.id), ["near", "far"])
    }

    func testEveryResultSurvivesOrdering() {
        let spaces = (1...7).map { space("s\($0)", straightLineMeters: Double($0) * 100) }
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "s3": route("s3", minutes: 5, routeMeters: 400),
            "s6": route("s6", minutes: 2, routeMeters: 700),
        ]
        let ordered = PrayerSpaceRouting.displayOrder(spaces, routes: routes)
        XCTAssertEqual(ordered.count, spaces.count, "ordering never drops a place to pray")
        XCTAssertEqual(Set(ordered.map(\.id)), Set(spaces.map(\.id)))
    }
}

// MARK: - Duplicate generic labels

final class PrayerSpaceGenericNameTests: XCTestCase {

    func testAnUnnamedResultIsRecognisedAsCarryingOnlyItsKind() {
        // What the screen was doing wrong: "Mosque" printed above "Mosque".
        XCTAssertTrue(space("a", name: "Mosque", kind: .mosque, straightLineMeters: 100).hasGenericName)
        XCTAssertTrue(space("b", name: "Musalla", kind: .musalla, straightLineMeters: 100).hasGenericName)
        XCTAssertTrue(space("c", name: "Prayer room", kind: .prayerRoom, straightLineMeters: 100).hasGenericName)
        XCTAssertTrue(space("d", name: "Prayer space", kind: .unknown, straightLineMeters: 100).hasGenericName)
    }

    func testCaseAndSurroundingWhitespaceDoNotDefeatIt() {
        XCTAssertTrue(space("a", name: "mosque", kind: .mosque, straightLineMeters: 100).hasGenericName)
        XCTAssertTrue(space("b", name: "  Mosque  ", kind: .mosque, straightLineMeters: 100).hasGenericName)
        XCTAssertTrue(space("c", name: "MOSQUE", kind: .mosque, straightLineMeters: 100).hasGenericName)
    }

    func testARealNameIsNeverSuppressed() {
        // The kind line still earns its place under a named result.
        for name in ["Al Noor Mosque", "Grand Mosque", "Mosque of Light", "Ibn Battuta Mosque",
                     "مسجد النور", "Prayer Room #12"] {
            XCTAssertFalse(
                space("x", name: name, kind: .mosque, straightLineMeters: 100).hasGenericName,
                name
            )
        }
    }

    func testANameMatchingADifferentKindsLabelIsNotSuppressed() {
        // "Musalla" under kind .mosque would render "Musalla" / "Mosque" — two different facts, both
        // worth showing. Only an exact match against its OWN kind is a duplicate.
        XCTAssertFalse(space("a", name: "Musalla", kind: .mosque, straightLineMeters: 100).hasGenericName)
        XCTAssertFalse(space("b", name: "Mosque", kind: .musalla, straightLineMeters: 100).hasGenericName)
    }

    func testTheProvidersFallbackNamesStillMatchTheseLabels() throws {
        // The strings live in MusallaService as well as in PrayerSpace, so this decodes an unnamed
        // element the way the app really does and checks the two have not drifted apart. If someone
        // rewords one of them, this fails instead of the duplicate label silently returning.
        let places = try MusallaService.decodePlaces(from: Data("""
        {"elements":[
          {"type":"way","id":1,"center":{"lat":25.20,"lon":55.27},
           "tags":{"amenity":"place_of_worship","religion":"muslim"}},
          {"type":"node","id":2,"lat":25.21,"lon":55.28,"tags":{"place_of_worship":"musalla"}}
        ]}
        """.utf8))
        let spaces = MusallaPrayerSpaceProvider.normalise(
            places, from: Coordinates(latitude: 25.1972, longitude: 55.2744)
        )
        XCTAssertEqual(spaces.count, 2)
        XCTAssertTrue(
            spaces.allSatisfy(\.hasGenericName),
            "an unnamed OSM record must be recognised as generic, or the duplicate label comes back"
        )
    }
}
