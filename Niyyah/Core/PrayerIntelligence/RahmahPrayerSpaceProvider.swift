import Foundation

/// Rahmah's own prayer spaces, presented through the same protocol the OpenStreetMap provider uses.
///
/// `PrayerSpaceService` is unchanged from the milestone that introduced it — which was the point of
/// defining it. A screen that can already show OSM results can show these without knowing anything
/// new, and `NearbyPrayerSpacesModel` takes its service as a parameter, so nothing about wiring this
/// in later requires a change to the model.
///
/// ## What this adds over the repository
///
/// Precision. The repository returns *candidates*: a CloudKit location index has a resolution of no
/// less than 10 km, so a 3 km query comes back with rows from a much wider area. This type applies
/// the real radius and the real ordering, using the one distance calculation on `PrayerSpace` so a
/// second formula cannot creep in.
///
/// ## Not wired up in this milestone
///
/// Nothing constructs this type. It has no default `init`, so it cannot be created without somebody
/// deliberately handing it a repository — which means there is no path by which the app could reach
/// CloudKit without that being written down explicitly.
struct RahmahPrayerSpaceProvider: PrayerSpaceService {

    private let repository: any PrayerSpaceRepository

    /// No default. Constructing this requires naming a store, so the CloudKit one can never be
    /// reached by accident.
    init(repository: any PrayerSpaceRepository) {
        self.repository = repository
    }

    /// The same default radius the OSM provider uses, so the two sources cannot disagree about how
    /// far "nearby" is once they are shown side by side.
    static let defaultRadiusMeters = MusallaPrayerSpaceProvider.defaultRadiusMeters

    func nearby(
        coordinates: Coordinates,
        radiusMeters: Int = RahmahPrayerSpaceProvider.defaultRadiusMeters
    ) async throws -> [PrayerSpace] {
        let candidates = try await repository.candidates(near: coordinates, radiusMeters: radiusMeters)
        return Self.normalise(candidates, from: coordinates, radiusMeters: radiusMeters)
    }

    /// Pure, so the radius rule and the ordering can be tested without a store of any kind.
    ///
    /// Every result carries `.rahmahSeed` and `.unconfirmed` — the latter comes from
    /// `SeededPrayerSpace.asPrayerSpace(from:)`, which takes no parameter that would let a caller
    /// claim otherwise. A seeded row means a dataset said this place exists. It does not mean anyone
    /// has prayed there, and this provider has no way to imply that it does.
    static func normalise(
        _ seeds: [SeededPrayerSpace],
        from origin: Coordinates,
        radiusMeters: Int
    ) -> [PrayerSpace] {
        seeds
            .map { $0.asPrayerSpace(from: origin) }
            // The filter the store could not apply. Inclusive of the boundary: a place exactly at
            // the radius is within it, and excluding it would be an arbitrary unkindness.
            .filter { $0.straightLineDistanceMeters <= Double(radiusMeters) }
            .sorted { $0.straightLineDistanceMeters < $1.straightLineDistanceMeters }
    }
}
