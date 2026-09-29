import Foundation
import CoreLocation

/// Where prayer spaces come from, as far as Prayer Intelligence is concerned.
///
/// The point of the protocol is that nothing above it knows about OpenStreetMap. Swapping in a
/// mosque database, a licensed provider, or one day Rahmah's own community-contributed places should
/// be a new conformance and nothing else — and in tests it is a stub, so no unit test ever reaches
/// Overpass.
protocol PrayerSpaceService: Sendable {
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace]
}

/// The first implementation: a thin adapter over the `MusallaService` the app already ships.
///
/// It owns no networking, no Overpass query, no OSM decoding and no radius logic — all of that stays
/// where it already works. What it does add is distance and ordering, because `MusallaService`
/// supplies neither: it returns `MusallaPlace` with `distanceMeters` left at its default of zero and
/// in whatever order Overpass answered. Today the existing finder screen computes both itself, in the
/// view. Doing it here instead means the two screens agree by construction rather than by two copies
/// of the same arithmetic staying in step.
struct MusallaPrayerSpaceProvider: PrayerSpaceService {

    /// `MusallaService`'s own default, used unchanged. Coverage needs measuring against the radius
    /// the app already ships before anything adaptive is worth building on top of it.
    static let defaultRadiusMeters = 3_000

    func nearby(coordinates: Coordinates, radiusMeters: Int = defaultRadiusMeters) async throws -> [PrayerSpace] {
        let places = try await MusallaService.shared.nearby(
            coordinates: coordinates,
            radiusMeters: radiusMeters
        )
        return Self.normalise(places, from: coordinates)
    }

    /// Pure, so the mapping can be tested without a network call.
    ///
    /// The kind comes only from `isDedicatedMusalla`, which `MusallaService` sets from the structured
    /// `place_of_worship=musalla` tag, identically for nodes, ways and relations. Nothing is inferred
    /// from a name. `.unknown` is therefore not reachable from this provider — it exists for providers that can genuinely be unsure, and
    /// leaving it unused here is more honest than manufacturing an ambiguity OSM's tagging does not
    /// actually express.
    static func normalise(_ places: [MusallaPlace], from origin: Coordinates) -> [PrayerSpace] {
        let originLocation = CLLocation(latitude: origin.latitude, longitude: origin.longitude)

        return places
            .map { place in
                let location = CLLocation(
                    latitude: place.coordinates.latitude,
                    longitude: place.coordinates.longitude
                )
                return PrayerSpace(
                    // `place.id` is already type-qualified ("way:123"), so this reads
                    // "osm:way:123". OSM ids repeat across element types, and a bare number would
                    // let a node and a way collide.
                    id: "osm:\(place.id)",
                    name: place.name,
                    kind: place.isDedicatedMusalla ? .musalla : .mosque,
                    coordinates: place.coordinates,
                    straightLineDistanceMeters: location.distance(from: originLocation),
                    source: .openStreetMap
                )
            }
            // Nearest first, and nothing else. A mosque does not outrank a musalla or the reverse —
            // which of them suits someone depends on how long they have and whether they want jamaah,
            // and this milestone knows neither.
            .sorted { $0.straightLineDistanceMeters < $1.straightLineDistanceMeters }
    }
}
