import CoreLocation
import Foundation

/// Somewhere a person could pray, normalised away from whichever provider found it.
///
/// Only fields that mean something today. The temptation with a model like this is to add empty
/// slots for wudu facilities, women's areas, opening hours, Jummah and accessibility because they are
/// obviously coming — but an optional that is always nil is indistinguishable from data we looked for
/// and did not find, and it invites UI that renders "unknown" as though it were an answer. When a
/// provider can actually supply those, the field arrives with it.
///
/// `venue` and `floor` arrive under exactly that rule: seeded records genuinely carry them, so they
/// are no longer speculative. They stay nil for an OpenStreetMap result because OSM does not know
/// them — and `source` is what tells the two kinds of nil apart.
struct PrayerSpace: Identifiable, Equatable, Sendable {

    /// Extensible on purpose: adding `.airportPrayerRoom` and the rest later needs no change to
    /// `PrayerSpaceService`, because the protocol speaks in `PrayerSpace`, not in cases.
    enum Kind: Equatable, Sendable {
        case mosque
        case musalla
        /// A prayer room inside another building — a mall, an airport, an office, a hospital. The
        /// category OpenStreetMap almost never carries and the one Rahmah exists to surface.
        case prayerRoom
        /// The provider found a prayer space but could not say what sort. Nothing infers a kind from
        /// a name: a place called "Al Noor Centre" might be a mosque, a school or an office.
        case unknown
    }

    enum Source: String, Equatable, Sendable {
        case openStreetMap
        /// A record from Rahmah's own store, seeded from a permissively licensed dataset.
        case rahmahSeed
    }

    /// Whether any Rahmah user has physically stood in this place and said so.
    ///
    /// Two cases, both true today, rather than a placeholder for a scoring system that does not
    /// exist. `.notTracked` is the honest answer for a runtime OpenStreetMap result: Rahmah holds no
    /// confirmation record for it and cannot, because confirming would mean writing an OSM-derived
    /// row into a database Rahmah owns. Counts and decay arrive with the milestone that can write
    /// them.
    enum Confirmation: Equatable, Sendable {
        case notTracked
        case unconfirmed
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
    /// The building this sits inside, when the record says so. Nil is "not known", never "none".
    let venue: String?
    /// A floor or level as the source expressed it — "L3", "Level 3", "5th Floor". Free text on
    /// purpose: a mall that numbers its floors LG/G/1/2 and an airport that numbers them by
    /// concourse do not share a scheme worth modelling.
    let floor: String?
    let confirmation: Confirmation
    /// False when `name` was composed by Rahmah — either the bare kind, or a description built from
    /// address metadata — rather than being something the source actually called this place.
    ///
    /// The screen uses it to decide whether a separate type line adds anything: under "Masjid Aysha"
    /// the word "Mosque" is useful, under "Mosque on Al Wasl Road" it is noise.
    let hasProviderName: Bool

    /// Defaults on the three new fields keep every existing call site compiling unchanged, which is
    /// the whole reason this initialiser is written out rather than left implicit.
    init(
        id: String,
        name: String,
        kind: Kind,
        coordinates: Coordinates,
        straightLineDistanceMeters: Double,
        source: Source,
        venue: String? = nil,
        floor: String? = nil,
        confirmation: Confirmation = .notTracked,
        hasProviderName: Bool = true
    ) {
        self.hasProviderName = hasProviderName
        self.id = id
        self.name = name
        self.kind = kind
        self.coordinates = coordinates
        self.straightLineDistanceMeters = straightLineDistanceMeters
        self.source = source
        self.venue = venue
        self.floor = floor
        self.confirmation = confirmation
    }

    /// The name a provider falls back to when the source carried none of its own.
    ///
    /// Both `MusallaService` and `FoursquareSeedNormaliser` produce one of these for an unnamed
    /// record, which for OpenStreetMap is most of them — 858 of Dubai's 1,080 mapped muslim places of
    /// worship have no name at all. The strings are duplicated in those providers rather than read
    /// from here, so `hasGenericNameTests` checks they still agree.
    static func genericName(for kind: Kind) -> String {
        switch kind {
        case .mosque: String(localized: "Mosque")
        case .musalla: String(localized: "Musalla")
        case .prayerRoom: String(localized: "Prayer room")
        case .unknown: String(localized: "Prayer space")
        }
    }

    /// True when the name says nothing the kind has not already said.
    ///
    /// An unnamed OpenStreetMap mosque arrives named "Mosque" and classified `.mosque`, so a row
    /// printing both reads "Mosque" above "Mosque". Neither line is wrong — there is genuinely
    /// nothing else to call the place — but printing it twice looks like a bug and wastes the row.
    /// The kind line is the one to drop: the name is what a person reads first.
    var hasGenericName: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(Self.genericName(for: kind)) == .orderedSame
    }

    /// The one distance calculation new code uses, so a second provider cannot quietly introduce a
    /// second formula. `CLLocation.distance(from:)` is a great-circle distance in metres — the same
    /// call `MusallaPrayerSpaceProvider` already makes inline, kept identical deliberately rather
    /// than reimplemented.
    static func straightLineDistanceMeters(from origin: Coordinates, to destination: Coordinates) -> Double {
        CLLocation(latitude: origin.latitude, longitude: origin.longitude)
            .distance(from: CLLocation(latitude: destination.latitude, longitude: destination.longitude))
    }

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
