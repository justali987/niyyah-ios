import XCTest
@testable import Niyyah

/// A stand-in store, so the provider's rules can be tested without CloudKit, a container, an
/// entitlement or a network. Records the calls it received, so a test can prove which origin and
/// radius actually reached the store.
private struct FakeRepository: PrayerSpaceRepository {
    var result: Result<[SeededPrayerSpace], Error>

    final class Log: @unchecked Sendable {
        var calls: [(coordinates: Coordinates, radiusMeters: Int)] = []
    }
    var log = Log()

    func candidates(near coordinates: Coordinates, radiusMeters: Int) async throws -> [SeededPrayerSpace] {
        log.calls.append((coordinates, radiusMeters))
        return try result.get()
    }
}

/// Tests for the read path over Rahmah's own store.
///
/// Nothing here touches CloudKit. `CloudKitPrayerSpaceRepository` is never instantiated by this
/// target — the provider takes its store as a parameter and the mapping is pure, so the whole read
/// path is exercised with no CloudKit code running at all.
final class RahmahPrayerSpaceProviderTests: XCTestCase {

    /// Dubai Mall, roughly.
    private let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)

    private let dataset = FoursquareDatasetMetadata(
        datasetVersion: "DEVELOPMENT FIXTURE — not for production",
        licence: "Apache-2.0",
        attribution: "DEVELOPMENT FIXTURE — not for production",
        importedAt: Date(timeIntervalSince1970: 1_750_000_000),
        isDevelopmentSeed: true
    )

    private func seed(
        id: String = "fsq_1",
        name: String = "Prayer Room",
        kind: PrayerSpace.Kind = .prayerRoom,
        lat: Double = 25.1972,
        lon: Double = 55.2744,
        venue: String? = nil,
        floor: String? = nil
    ) -> SeededPrayerSpace {
        SeededPrayerSpace(
            id: id,
            name: name,
            kind: kind,
            coordinates: Coordinates(latitude: lat, longitude: lon),
            venue: venue,
            floor: floor,
            countryCode: "AE",
            source: .foursquare,
            provenance: SeedProvenance(
                sourceRecordID: String(id.dropFirst(4)),
                sourceLicence: dataset.licence,
                sourceAttribution: dataset.attribution,
                sourceDatasetVersion: dataset.datasetVersion,
                sourceRefreshedAt: nil,
                importedAt: dataset.importedAt,
                isDevelopmentSeed: dataset.isDevelopmentSeed
            )
        )
    }

    // MARK: - Mapping

    func testSeedsBecomePrayerSpaces() async throws {
        let provider = RahmahPrayerSpaceProvider(
            repository: FakeRepository(result: .success([seed(name: "Prayer Room #12")]))
        )
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)

        XCTAssertEqual(spaces.count, 1)
        XCTAssertEqual(spaces[0].name, "Prayer Room #12")
        XCTAssertEqual(spaces[0].kind, .prayerRoom)
        XCTAssertEqual(spaces[0].id, "fsq_1", "the stable seed id carries through unchanged")
    }

    func testEverySeedIsUnconfirmed() async throws {
        // The rule the whole trust model rests on. A seeded row means a dataset said this place
        // exists; it does not mean anybody prayed there. There is no parameter anywhere that would
        // let a caller present one as the other.
        let provider = RahmahPrayerSpaceProvider(
            repository: FakeRepository(result: .success([
                seed(id: "fsq_1"), seed(id: "fsq_2", lat: 25.1980), seed(id: "fsq_3", lat: 25.1990),
            ]))
        )
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
        XCTAssertEqual(spaces.count, 3)
        XCTAssertTrue(spaces.allSatisfy { $0.confirmation == .unconfirmed })
    }

    func testSourceIsAlwaysRahmahSeed() async throws {
        let provider = RahmahPrayerSpaceProvider(repository: FakeRepository(result: .success([seed()])))
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
        XCTAssertEqual(spaces[0].source, .rahmahSeed)
        XCTAssertNotEqual(spaces[0].source, .openStreetMap)
    }

    func testVenueAndFloorSurviveTheMapping() async throws {
        let provider = RahmahPrayerSpaceProvider(
            repository: FakeRepository(result: .success([
                seed(venue: "Dubai Mall", floor: "L3"),
            ]))
        )
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
        XCTAssertEqual(spaces[0].venue, "Dubai Mall")
        XCTAssertEqual(spaces[0].floor, "L3")
    }

    // MARK: - The radius the store could not enforce

    func testCandidatesBeyondTheRadiusAreDropped() async throws {
        // CloudKit's location index has a resolution of no less than 10 km, so a 3 km query comes
        // back with rows from a much wider area. This is the filter that makes the requested radius
        // mean something. The far row is ~5 km north of the origin.
        let provider = RahmahPrayerSpaceProvider(
            repository: FakeRepository(result: .success([
                seed(id: "fsq_near", name: "Near", lat: 25.1981),
                seed(id: "fsq_far", name: "Far", lat: 25.2422),
            ]))
        )
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
        XCTAssertEqual(spaces.map(\.name), ["Near"], "the over-fetched row is filtered out on device")
    }

    func testTheRadiusBoundaryIsInclusive() {
        // A place exactly at the radius is within it. Excluding it would be an arbitrary unkindness
        // to whatever sits on the line.
        let edge = seed(id: "fsq_edge", name: "Edge", lat: 25.1972, lon: 55.2744)
        let spaces = RahmahPrayerSpaceProvider.normalise([edge], from: origin, radiusMeters: 0)
        XCTAssertEqual(spaces.count, 1, "zero metres away, zero-metre radius — still within")
    }

    func testNearestFirst() {
        let seeds = [
            seed(id: "fsq_3", name: "Furthest", lat: 25.2100, lon: 55.2900),
            seed(id: "fsq_1", name: "Nearest", lat: 25.1975, lon: 55.2748),
            seed(id: "fsq_2", name: "Middle", lat: 25.2000, lon: 55.2800),
        ]
        let spaces = RahmahPrayerSpaceProvider.normalise(seeds, from: origin, radiusMeters: 5000)
        XCTAssertEqual(spaces.map(\.name), ["Nearest", "Middle", "Furthest"])
        XCTAssertLessThan(spaces[0].straightLineDistanceMeters, spaces[1].straightLineDistanceMeters)
        XCTAssertLessThan(spaces[1].straightLineDistanceMeters, spaces[2].straightLineDistanceMeters)
    }

    func testDistanceIsMeasuredFromTheSearchOrigin() {
        let spaces = RahmahPrayerSpaceProvider.normalise(
            [seed(lat: 25.1981, lon: 55.2744)], from: origin, radiusMeters: 3000
        )
        // ~100 m north. Generous tolerance: the assertion is that a real distance was computed from
        // the origin, not that a particular formula was reimplemented here.
        XCTAssertEqual(spaces[0].straightLineDistanceMeters, 100, accuracy: 20)
    }

    // MARK: - Outcomes that are not errors

    func testEmptyIsASuccessfulResultNotAFailure() async throws {
        let provider = RahmahPrayerSpaceProvider(repository: FakeRepository(result: .success([])))
        let spaces = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
        XCTAssertTrue(spaces.isEmpty, "nothing seeded nearby is an answer about the seed, not an error")
    }

    func testRepositoryFailurePropagates() async {
        let provider = RahmahPrayerSpaceProvider(
            repository: FakeRepository(result: .failure(PrayerSpaceRepositoryError.unavailable))
        )
        do {
            _ = try await provider.nearby(coordinates: origin, radiusMeters: 3000)
            XCTFail("expected the store's failure to reach the caller")
        } catch {
            XCTAssertEqual(error as? PrayerSpaceRepositoryError, .unavailable)
        }
    }

    // MARK: - What reaches the store

    func testTheOriginAndRadiusReachTheRepositoryUnchanged() async throws {
        let repository = FakeRepository(result: .success([]))
        let provider = RahmahPrayerSpaceProvider(repository: repository)

        _ = try await provider.nearby(coordinates: origin, radiusMeters: 1500)

        XCTAssertEqual(repository.log.calls.count, 1)
        XCTAssertEqual(repository.log.calls[0].coordinates, origin)
        XCTAssertEqual(repository.log.calls[0].radiusMeters, 1500)
    }

    func testDefaultRadiusAgreesWithTheOpenStreetMapProvider() {
        // The two sources will be shown side by side. If they disagreed about how far "nearby" is,
        // one list would end where the other carried on, for no reason a user could see.
        XCTAssertEqual(
            RahmahPrayerSpaceProvider.defaultRadiusMeters,
            MusallaPrayerSpaceProvider.defaultRadiusMeters
        )
    }

    // MARK: - Schema constants

    func testKindRoundTripsThroughItsStoredRepresentation() {
        typealias Kinds = CloudKitPrayerSpaceSchema.KindValue
        for kind in [PrayerSpace.Kind.mosque, .musalla, .prayerRoom, .unknown] {
            XCTAssertEqual(Kinds.kind(for: Kinds.string(for: kind)), kind)
        }
        XCTAssertEqual(Kinds.kind(for: "somethingAFutureBuildInvented"), .unknown,
                       "an unrecognised kind is still a real place to pray — it is not dropped")
        XCTAssertEqual(Kinds.kind(for: nil), .unknown)
    }
}
