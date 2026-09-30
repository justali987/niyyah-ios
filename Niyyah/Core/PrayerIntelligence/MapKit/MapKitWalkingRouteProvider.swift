import CoreLocation
import Foundation
import MapKit

/// Walking routes from Apple's own routing service.
///
/// **The only file in Prayer Intelligence that imports MapKit.** Everything above it speaks
/// `PrayerSpaceRoutingService` and `PrayerSpaceRoute`, so the feature does not depend on MapKit and
/// a different routing source later is a new conformance beside this one. (Qibla and the Journey
/// prayer-space finder import MapKit too, and predate this — neither is touched here.)
///
/// Nothing is persisted. A route is only true for the position it was calculated from, so caching
/// one would mean showing a walking time from where the person used to be standing.
struct MapKitWalkingRouteProvider: PrayerSpaceRoutingService {

    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] {
        guard !spaces.isEmpty else { return [:] }

        // Concurrently, because these are independent network calls and five in series would make
        // the list visibly late. `PrayerSpace` and `Coordinates` are both Sendable; the MapKit types
        // are not, and are created and consumed entirely inside each child task so none of them ever
        // crosses a task boundary.
        return await withTaskGroup(of: (PrayerSpace.ID, PrayerSpaceRoute?).self) { group in
            for space in spaces {
                group.addTask {
                    (space.id, await Self.walkingRoute(to: space, from: origin))
                }
            }

            var routes: [PrayerSpace.ID: PrayerSpaceRoute] = [:]
            for await (id, route) in group {
                // A space that did not route is left out rather than recorded as a failure. The
                // screen shows its straight-line distance alone, which is still true.
                if let route { routes[id] = route }
            }
            return routes
        }
    }

    /// One route, or nil.
    ///
    /// Every failure mode collapses to nil on purpose: no walkable path, a destination Apple has no
    /// pedestrian entrance for, throttling, no network. None of them is worth distinguishing here,
    /// because the caller's behaviour is identical in every case — show the distance, say nothing
    /// about time. Inventing a walking estimate from an assumed pace would be the alternative, and a
    /// fabricated "6 min walk" that is really twenty minutes across a motorway is exactly the kind of
    /// small lie that makes someone miss a prayer.
    private static func walkingRoute(to space: PrayerSpace, from origin: Coordinates) async -> PrayerSpaceRoute? {
        let request = MKDirections.Request()
        request.source = MKMapItem(
            placemark: MKPlacemark(
                coordinate: CLLocationCoordinate2D(latitude: origin.latitude, longitude: origin.longitude)
            )
        )
        request.destination = MKMapItem(
            placemark: MKPlacemark(
                coordinate: CLLocationCoordinate2D(
                    latitude: space.coordinates.latitude,
                    longitude: space.coordinates.longitude
                )
            )
        )
        request.transportType = .walking
        // One route is all that is shown. Asking for alternates costs more and answers a question
        // nobody is being asked.
        request.requestsAlternateRoutes = false

        do {
            let response = try await MKDirections(request: request).calculate()
            guard let route = response.routes.first else { return nil }
            return PrayerSpaceRoute(
                prayerSpaceID: space.id,
                walkingDuration: route.expectedTravelTime,
                routeDistanceMeters: route.distance
            )
        } catch {
            return nil
        }
    }
}

/// Handing a prayer space over to Apple Maps.
///
/// Lives in this file so MapKit stays confined to it. Rahmah builds no navigation of its own:
/// turn-by-turn walking guidance is a solved problem that Maps does better, and a half-built version
/// inside a prayer app would be worse than the handoff in every respect.
enum PrayerSpaceDirections {

    /// Opens Apple Maps with walking directions to this space.
    ///
    /// Needs no permission and no entitlement — it is a URL handoff to another app, and the location
    /// permission Rahmah already holds was used to find the space in the first place.
    @MainActor
    static func openInAppleMaps(_ space: PrayerSpace) {
        let destination = MKMapItem(
            placemark: MKPlacemark(
                coordinate: CLLocationCoordinate2D(
                    latitude: space.coordinates.latitude,
                    longitude: space.coordinates.longitude
                )
            )
        )
        destination.name = space.name
        // Returns whether Maps accepted the handoff. Nothing useful to do with it either way: if
        // Maps did not open, saying so would only tell the user something they can already see.
        _ = destination.openInMaps(
            launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking]
        )
    }
}
