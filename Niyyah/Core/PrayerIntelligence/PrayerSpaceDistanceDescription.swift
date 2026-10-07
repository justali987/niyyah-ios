import Foundation

/// The two distances nearby search can know, worded so neither is mistaken for the other.
///
/// `PrayerSpace.straightLineDistanceMeters` is a great-circle measure from the search origin. It is
/// how candidates are found and shortlisted, and it says nothing about the streets between. A routed
/// walk is longer — sometimes much longer, across a highway or a fence line — and is the only
/// distance that goes with a walking time. Printing the first beside "N min walk" read as if it were
/// the second.
enum PrayerSpaceDistanceDescription {

    /// For a place with a walking route: the route's own distance, as MapKit calculated it.
    static func routed(_ route: PrayerSpaceRoute) -> String {
        let distance = route.routeDistanceText
        return String(localized: "\(distance) by walking route")
    }

    /// For a place without one: the straight-line distance, said to be exactly that, and not as a
    /// walk.
    static func straightLine(_ space: PrayerSpace) -> String {
        let distance = space.distanceText
        return String(localized: "\(distance) away in a straight line")
    }
}
