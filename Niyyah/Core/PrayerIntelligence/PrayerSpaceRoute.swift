import Foundation

/// A real walking route to one prayer space.
///
/// Deliberately separate from `PrayerSpace` rather than fields on it. A prayer space is a place and
/// exists whether or not anyone can route to it; a route is an answer to "how do I get there from
/// where I am standing right now", which expires the moment the person moves. Keeping them apart is
/// also what stops the walking numbers from overwriting the straight-line distance — the two are
/// different measurements and the UI shows both.
struct PrayerSpaceRoute: Equatable, Sendable {

    /// Which prayer space this is a route to. `PrayerSpace.id` is already namespaced by provider, so
    /// this cannot be confused across sources.
    let prayerSpaceID: PrayerSpace.ID

    /// What Apple's routing service expects the walk to take, in seconds.
    let walkingDuration: TimeInterval

    /// How far the walk actually is, following streets — not the straight line. Usually longer, and
    /// sometimes much longer: a mosque across a motorway can be 200 m away and a 2 km walk.
    let routeDistanceMeters: Double

    /// Whole minutes, rounded up, never below one.
    ///
    /// Rounded up because arriving late to a prayer is the error that matters; a 90-second walk shown
    /// as "1 min" is honest, shown as "2 min" is merely cautious, and shown as "0 min" is useless.
    var walkingMinutes: Int {
        Self.walkingMinutes(for: walkingDuration)
    }

    /// The same rule, reachable without a route value.
    ///
    /// `PrayerOpportunityFacts` carries a duration rather than a whole route, and needs to render it
    /// the same way a row does — "a 46 min walk" in a sentence has to agree with "46 min walk" in the
    /// list above it. Extracted rather than written twice: two copies of a rounding rule is how the
    /// same walk ends up displayed as two different numbers on one screen.
    static func walkingMinutes(for duration: TimeInterval) -> Int {
        max(1, Int((duration / 60).rounded(.up)))
    }

    /// The route's own distance, formatted the same way straight-line distances are, so the two read
    /// consistently when shown together.
    var routeDistanceText: String {
        PrayerSpace.distanceText(forMeters: routeDistanceMeters)
    }
}
