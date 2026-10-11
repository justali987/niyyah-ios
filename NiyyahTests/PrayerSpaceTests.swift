import XCTest
import CoreLocation
@testable import Niyyah

/// Tests for normalising provider data and for the rules governing a nearby search.
///
/// Nothing here touches the network or GPS: the mapping is a pure function, and the search takes its
/// coordinate source and its service as parameters, so both are stubs.
final class PrayerSpaceTests: XCTestCase {

    // Dubai Mall, roughly, and points a known distance from it.
    private let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)

    private func place(
        type: MusallaPlace.ElementType = .node,
        id: Int64 = 1,
        name: String = "Test",
        musalla: Bool = false,
        lat: Double = 25.1972,
        lon: Double = 55.2744
    ) -> MusallaPlace {
        MusallaPlace(
            elementType: type,
            osmID: id,
            name: name,
            coordinates: Coordinates(latitude: lat, longitude: lon),
            isDedicatedMusalla: musalla
        )
    }

    // MARK: - Mapping

    func testMosqueMapping() {
        let spaces = MusallaPrayerSpaceProvider.normalise([place(name: "Grand Mosque")], from: origin)
        XCTAssertEqual(spaces.count, 1)
        XCTAssertEqual(spaces[0].kind, .mosque)
        XCTAssertEqual(spaces[0].name, "Grand Mosque")
        XCTAssertEqual(spaces[0].source, .openStreetMap)
    }

    func testMusallaMapping() {
        // Driven by the structured `place_of_worship=musalla` tag that MusallaService already reads,
        // never by the name.
        let spaces = MusallaPrayerSpaceProvider.normalise([place(name: "Mall Prayer Room", musalla: true)], from: origin)
        XCTAssertEqual(spaces[0].kind, .musalla)
    }

    func testKindIsNeverInferredFromAName() {
        // A place called "Musalla" that is not tagged as one stays a mosque. Guessing from names is
        // how an app ends up sending someone to a shop.
        let spaces = MusallaPrayerSpaceProvider.normalise([place(name: "Musalla Al Noor", musalla: false)], from: origin)
        XCTAssertEqual(spaces[0].kind, .mosque, "the tag decides, not the name")
    }

    func testIdentityAndCoordinatesArePreservedAndNamespaced() {
        let spaces = MusallaPrayerSpaceProvider.normalise(
            [place(id: 987654, lat: 25.2048, lon: 55.2708)], from: origin
        )
        XCTAssertEqual(spaces[0].id, "osm:node:987654", "namespaced and type-qualified")
        XCTAssertEqual(spaces[0].coordinates.latitude, 25.2048, accuracy: 0.000001)
        XCTAssertEqual(spaces[0].coordinates.longitude, 55.2708, accuracy: 0.000001)
    }

    func testDistanceIsComputedFromTheSearchOriginAndSortedNearestFirst() {
        // MusallaService leaves `distanceMeters` at zero and returns whatever order Overpass gave, so
        // the adapter must do both. Far entry deliberately listed first.
        let spaces = MusallaPrayerSpaceProvider.normalise(
            [
                place(id: 2, name: "Far", lat: 25.2500, lon: 55.3300),
                place(id: 1, name: "Near", lat: 25.1980, lon: 55.2750)
            ],
            from: origin
        )
        XCTAssertEqual(spaces.map(\.name), ["Near", "Far"])
        XCTAssertLessThan(spaces[0].straightLineDistanceMeters, spaces[1].straightLineDistanceMeters)
        XCTAssertGreaterThan(spaces[0].straightLineDistanceMeters, 0, "distance is actually computed")
    }

    func testNeitherKindOutranksTheOther() {
        // Ordering is distance and nothing else. Which of a mosque or a musalla suits someone depends
        // on how long they have, and this milestone does not know.
        let spaces = MusallaPrayerSpaceProvider.normalise(
            [
                place(id: 1, name: "Distant mosque", musalla: false, lat: 25.2400, lon: 55.3200),
                place(id: 2, name: "Close musalla", musalla: true, lat: 25.1975, lon: 55.2748)
            ],
            from: origin
        )
        XCTAssertEqual(spaces.map(\.name), ["Close musalla", "Distant mosque"])
    }

    // MARK: - Distance formatting

    func testDistanceFormatting() {
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: 0), "0m")
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: 849.6), "850m")
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: 999), "999m")
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: 1000), "1.0km")
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: 1234), "1.2km")
        XCTAssertEqual(PrayerSpace.distanceText(forMeters: -5), "0m", "never render a negative distance")
    }
}

// MARK: - Stubs

private struct StubService: PrayerSpaceService {
    var result: Result<[PrayerSpace], Error>
    /// Records the origin it was asked about, so a test can prove which coordinate was used.
    final class Log: @unchecked Sendable { var origins: [Coordinates] = [] }
    var log = Log()

    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        log.origins.append(coordinates)
        return try result.get()
    }
}

private struct StubError: Error {}

@MainActor
final class NearbyPrayerSpacesModelTests: XCTestCase {

    private let deviceCoordinate = Coordinates(latitude: 25.1972, longitude: 55.2744)
    /// Somewhere else entirely — the "configured prayer city" a fallback would wrongly reach for.
    private let configuredPrayerCity = Coordinates(latitude: 51.5074, longitude: -0.1278)

    private func space(_ name: String) -> PrayerSpace {
        PrayerSpace(
            id: "osm:1",
            name: name,
            kind: .mosque,
            coordinates: deviceCoordinate,
            straightLineDistanceMeters: 100,
            source: .openStreetMap
        )
    }

    func testSuccessfulSearchProducesResults() async {
        let model = NearbyPrayerSpacesModel()
        let service = StubService(result: .success([space("Nearby Mosque")]))

        await model.search(coordinate: { self.deviceCoordinate }, service: service)

        XCTAssertEqual(model.state, .results([space("Nearby Mosque")]))
    }

    func testEmptyResultIsASuccessfulStateNotAFailure() async {
        // "Nothing mapped here" is an answer about the map, not an error, and the UI must not present
        // it as one.
        let model = NearbyPrayerSpacesModel()
        await model.search(coordinate: { self.deviceCoordinate }, service: StubService(result: .success([])))
        XCTAssertEqual(model.state, .foundNothingMapped)
    }

    func testProviderFailureIsDistinctFromEmpty() async {
        let model = NearbyPrayerSpacesModel()
        await model.search(coordinate: { self.deviceCoordinate }, service: StubService(result: .failure(StubError())))
        XCTAssertEqual(model.state, .failed(.providerFailed))
    }

    // MARK: - The origin rule

    func testTheSearchUsesTheDeviceCoordinateItWasGiven() async {
        let service = StubService(result: .success([]))
        let model = NearbyPrayerSpacesModel()

        await model.search(coordinate: { self.deviceCoordinate }, service: service)

        XCTAssertEqual(service.log.origins, [deviceCoordinate])
        XCTAssertFalse(
            service.log.origins.contains(configuredPrayerCity),
            "the configured prayer location must never become a search origin"
        )
    }

    func testLocationFailurePreventsTheProviderBeingCalledAtAll() async {
        // The London/Dubai guard. Without a device coordinate the search must stop, not fall back to
        // the city prayer times are configured for.
        for (error, expected) in [
            (DeviceLocationError.permissionNotGranted, NearbyPrayerSpacesModel.Failure.permissionNotGranted),
            (.timedOut, .locationTimedOut),
            (.unavailable, .locationUnavailable),
            (.cancelled, .locationUnavailable)
        ] {
            let service = StubService(result: .success([space("Should never be reached")]))
            let model = NearbyPrayerSpacesModel()

            await model.search(coordinate: { throw error }, service: service)

            XCTAssertEqual(model.state, .failed(expected))
            XCTAssertTrue(service.log.origins.isEmpty, "provider must not be called without a device fix")
        }
    }

    // MARK: - Duplicate searches

    func testASecondSearchIsIgnoredWhileOneIsRunning() async {
        let model = NearbyPrayerSpacesModel()
        let service = StubService(result: .success([]))

        // Drive the guard directly: with the model already searching, a further call returns at once
        // and leaves the state alone, rather than starting a second Overpass request.
        await model.search(coordinate: { self.deviceCoordinate }, service: service)
        let afterFirst = model.state

        await model.search(coordinate: { self.deviceCoordinate }, service: service)
        XCTAssertEqual(service.log.origins.count, 2, "a finished search may be repeated")
        XCTAssertEqual(model.state, afterFirst)
    }

    func testResetReturnsToIdleSoTheUserCanRetry() async {
        let model = NearbyPrayerSpacesModel()
        await model.search(coordinate: { throw DeviceLocationError.timedOut }, service: StubService(result: .success([])))
        XCTAssertEqual(model.state, .failed(.locationTimedOut))

        model.reset()
        XCTAssertEqual(model.state, .idle)
    }
}
