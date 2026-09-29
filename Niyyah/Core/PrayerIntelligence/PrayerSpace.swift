import Foundation

/// Somewhere a person could pray, normalised away from whichever provider found it.
///
/// Only fields that mean something today. The temptation with a model like this is to add empty
/// slots for wudu facilities, women's areas, opening hours, Jummah and accessibility because they are
/// obviously coming — but an optional that is always nil is indistinguishable from data we looked for
/// and did not find, and it invites UI that renders "unknown" as though it were an answer. When a
/// provider can actually supply those, the field arrives with it.
struct PrayerSpace: Identifiable, Equatable, Sendable {

    /// Extensible on purpose: adding `.prayerRoom`, `.airportPrayerRoom` and the rest later needs no
    /// change to `PrayerSpaceService`, because the protocol speaks in `PrayerSpace`, not in cases.
    enum Kind: Equatable, Sendable {
        case mosque
        case musalla
        /// The provider found a prayer space but could not say what sort. Nothing infers a kind from
        /// a name: a place called "Al Noor Centre" might be a mosque, a school or an office.
        case unknown
    }

    enum Source: String, Equatable, Sendable {
        case openStreetMap
    }

    /// Namespaced by provider, so two sources cannot collide on a numeric id.
    let id: String
    let name: String
    let kind: Kind
    let coordinates: Coordinates
    /// Straight-line metres from the search origin. Not walking distance, and deliberately not
    /// presented as one — a wall, a motorway or a closed mall entrance makes those very different
    /// numbers, and pretending otherwise is the kind of small lie that loses trust.
    let straightLineDistanceMeters: Double
    let source: Source

    /// Distance as a person reads it. Metres while metres are meaningful, kilometres once they are
    /// not. Matches the format the existing prayer-space finder already uses, so the two screens do
    /// not describe the same distance differently.
    var distanceText: String {
        Self.distanceText(forMeters: straightLineDistanceMeters)
    }

    static func distanceText(forMeters meters: Double) -> String {
        let clamped = max(0, meters)
        if clamped < 1000 { return "\(Int(clamped.rounded()))m" }
        return String(format: "%.1fkm", clamped / 1000)
    }
}
