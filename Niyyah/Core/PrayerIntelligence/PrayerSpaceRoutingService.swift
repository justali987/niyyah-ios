import Foundation

/// Where walking routes come from.
///
/// The point of the protocol is the same as `PrayerSpaceService`'s: nothing above it knows about
/// MapKit. `MKDirections`, `MKMapItem` and `MKPlacemark` appear in exactly one file in the codebase,
/// and in tests this is a fake, so no unit test ever makes a live routing request.
///
/// ## Why this does not throw
///
/// A route that cannot be calculated is an ordinary outcome, not an error. Apple's routing service
/// declines for perfectly good reasons — no pedestrian path, a destination inside a building it has
/// no walkable entrance for, throttling, no network — and none of those should cost the user the
/// prayer space itself. So the result is a dictionary keyed by prayer space: a space that routed
/// appears, a space that did not is simply absent, and the caller shows the straight-line distance
/// alone for anything missing. There is no failure state to handle because there is nothing the
/// caller would do differently.
protocol PrayerSpaceRoutingService: Sendable {

    /// Best-effort walking routes for the spaces given. Missing keys mean no route was available.
    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute]
}

/// Rules about *which* prayer spaces are worth routing.
///
/// A namespace rather than methods on the model, so the shortlisting rule can be tested without the
/// main actor — a static on a `@MainActor` type is awkward to read from a synchronous assertion, as
/// this project has already learned once.
enum PrayerSpaceRouting {

    /// How many candidates get a routing request.
    ///
    /// Every route is a separate network call to Apple's routing service, which throttles, so this
    /// is not a number to raise casually. Five is enough that the walking order can differ
    /// meaningfully from the straight-line order — the whole reason for routing at all — while
    /// staying well inside what the service will answer in one go.
    static let shortlistLimit = 5

    /// The nearest few by straight-line distance.
    ///
    /// Straight-line is the right basis for *shortlisting* even though it is the wrong basis for
    /// *ranking*: it is the only distance available before any routing happens, and something 3 km
    /// away in a straight line is not going to turn out to be the shortest walk.
    static func shortlist(_ spaces: [PrayerSpace], limit: Int = shortlistLimit) -> [PrayerSpace] {
        guard limit > 0 else { return [] }
        return Array(
            spaces
                .sorted { $0.straightLineDistanceMeters < $1.straightLineDistanceMeters }
                .prefix(limit)
        )
    }

    /// The order to *show* results in, once routes are known.
    ///
    /// Routed spaces come first, soonest walk first; everything else follows in the order it arrived,
    /// which is nearest-first from the provider. This is presentation only — the shortlist is still
    /// chosen by straight-line distance, because that is the only distance that exists before any
    /// routing happens.
    ///
    /// Why it matters, from a real device in Dubai: 841 m away was a 46-minute walk while 959 m away
    /// was 30 minutes. Ordering by straight line put a place 16 minutes further away at the top of
    /// the list. Walking time is the number a person can act on.
    ///
    /// Nothing here is labelled best, recommended or nearest. The list is ordered; it makes no claim
    /// about which place someone should choose, which depends on things Rahmah does not know.
    static func displayOrder(
        _ spaces: [PrayerSpace],
        routes: [PrayerSpace.ID: PrayerSpaceRoute]
    ) -> [PrayerSpace] {
        guard !routes.isEmpty else { return spaces }

        var routed: [(space: PrayerSpace, route: PrayerSpaceRoute)] = []
        var unrouted: [PrayerSpace] = []
        for space in spaces {
            if let route = routes[space.id] {
                routed.append((space, route))
            } else {
                // A space Apple could not route is still a real place to pray. It keeps its position
                // relative to the other unrouted ones rather than being dropped or buried.
                unrouted.append(space)
            }
        }

        // Written as an explicit partition-then-sort because `sorted(by:)` is not guaranteed stable,
        // and the unrouted tail must keep the provider's nearest-first order exactly.
        let byWalk = routed.sorted { left, right in
            left.route.walkingDuration == right.route.walkingDuration
                ? left.space.straightLineDistanceMeters < right.space.straightLineDistanceMeters
                : left.route.walkingDuration < right.route.walkingDuration
        }

        return byWalk.map(\.space) + unrouted
    }
}
