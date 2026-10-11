import Foundation

/// Where a record in Rahmah's own prayer-space store came from.
///
/// This is deliberately a *different* enum from `PrayerSpace.Source`, and it deliberately has no
/// OpenStreetMap case. That absence is the load-bearing part of the design, not an oversight.
///
/// OpenStreetMap is ODbL, which is share-alike. Merging OSM rows into a database Rahmah owns would
/// make that database a Derivative Database, and the licence would then oblige Rahmah to offer the
/// whole thing — including the community confirmations and indoor directions that are the entire
/// point of building it — under ODbL on request. Keeping OSM to a runtime lookup that is merged at
/// display time and never persisted avoids the question rather than arguing it.
///
/// Because the rule lives in the type, it is testable: `SeedSource(rawValue: "openStreetMap")` is
/// nil, and there is no initialiser anywhere that turns a `PrayerSpace` back into a
/// `SeededPrayerSpace`. A future `rahmahCommunity` case arrives with the milestone that can
/// actually write one.
enum SeedSource: String, Codable, Equatable, Sendable {
    case foursquare
}

/// Everything needed to audit a seeded record back to the release that produced it, and to
/// discharge the licence that came with it.
///
/// Nothing here is hardcoded. The February 2025 public mirror and the current Foursquare release
/// carry different NOTICE text, and a record that cannot say which dataset produced it cannot be
/// corrected when that dataset is superseded — there is nothing to correct it against. So the
/// licence string, the attribution string and the dataset version all travel with the row, read
/// from whatever NOTICE shipped alongside the data.
struct SeedProvenance: Codable, Equatable, Sendable {

    /// The source's own identifier, preserved verbatim — `fsq_place_id` for Foursquare. This is what
    /// makes a later re-import an update rather than a duplicate.
    let sourceRecordID: String

    /// SPDX-style licence identifier as the dataset declares it, e.g. `Apache-2.0`.
    let sourceLicence: String

    /// The attribution line the dataset's NOTICE requires, e.g. `© 2025 Foursquare Labs, Inc.`
    /// Read from that NOTICE, never composed here.
    let sourceAttribution: String

    /// Which release produced this row, e.g. `fsq-os-places/2026-08-11`. Without it, a coverage
    /// problem cannot be traced to the extract that caused it.
    let sourceDatasetVersion: String

    /// When the *source* last verified the place, where the dataset says. Foursquare's
    /// `date_refreshed` ranges from 2011 to the present, so this is the difference between a record
    /// checked last year and one untouched for a decade.
    let sourceRefreshedAt: Date?

    /// When Rahmah imported it.
    let importedAt: Date

    /// True for anything derived from a development extract rather than the production release.
    ///
    /// Exists so development rows are removable with one query instead of being identified by
    /// guesswork. The stale public mirror is fine for exercising the normaliser and must never be
    /// mistaken for the seed users see.
    let isDevelopmentSeed: Bool

    init(
        sourceRecordID: String,
        sourceLicence: String,
        sourceAttribution: String,
        sourceDatasetVersion: String,
        sourceRefreshedAt: Date? = nil,
        importedAt: Date,
        isDevelopmentSeed: Bool
    ) {
        self.sourceRecordID = sourceRecordID
        self.sourceLicence = sourceLicence
        self.sourceAttribution = sourceAttribution
        self.sourceDatasetVersion = sourceDatasetVersion
        self.sourceRefreshedAt = sourceRefreshedAt
        self.importedAt = importedAt
        self.isDevelopmentSeed = isDevelopmentSeed
    }
}

/// One prayer space in Rahmah's own store, as it is stored rather than as it is displayed.
///
/// Distinct from `PrayerSpace` on purpose. `PrayerSpace` is what a screen renders and carries a
/// distance from wherever the person happens to be standing; this is a durable record that knows
/// nothing about any particular search. The mapping goes one way only.
struct SeededPrayerSpace: Identifiable, Equatable, Sendable {

    /// `fsq_<fsq_place_id>`. Stable across re-imports, and source-qualified so a second dataset
    /// cannot collide with a Foursquare id.
    let id: String
    let name: String
    let kind: PrayerSpace.Kind
    let coordinates: Coordinates
    /// The building it sits inside, where the source says so.
    let venue: String?
    /// A floor as the source expressed it. Extracted from free text, so a hint rather than a fact.
    let floor: String?
    /// ISO 3166-1 alpha-2. Present so v1 can stay UAE-only with a cheap equality filter instead of
    /// a geographic one.
    let countryCode: String
    let source: SeedSource
    let provenance: SeedProvenance

    /// Project this record into something a screen can show, relative to where the person is.
    ///
    /// Every seed maps to `.unconfirmed` without exception. A seeded row means "a dataset said this
    /// exists", which is not the same claim as "somebody prayed here", and the UI must never be able
    /// to present the first as though it were the second. There is no parameter that would let a
    /// caller override it.
    func asPrayerSpace(from origin: Coordinates) -> PrayerSpace {
        PrayerSpace(
            id: id,
            name: name,
            kind: kind,
            coordinates: coordinates,
            straightLineDistanceMeters: PrayerSpace.straightLineDistanceMeters(from: origin, to: coordinates),
            source: .rahmahSeed,
            venue: venue,
            floor: floor,
            confirmation: .unconfirmed
        )
    }
}
