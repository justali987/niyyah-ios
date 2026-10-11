import Foundation

/// Field and record names for the `PrayerSpace` record type, in one place.
///
/// Deliberately free of `import CloudKit`: these are strings, they have to match what is configured
/// in the CloudKit Console by hand, and keeping them here means a test can assert them without the
/// test target touching CloudKit at all. A typo in a field name is a runtime failure in CloudKit,
/// not a compile error, so the names exist once rather than at every call site.
enum CloudKitPrayerSpaceSchema {

    /// The container these records live in.
    ///
    /// Not yet created in the Apple Developer portal, and nothing in this milestone reaches it — the
    /// entitlement, the container and the schema are all deferred to the first milestone that
    /// actually runs a query. The identifier is recorded here so that milestone has one thing fewer
    /// to decide.
    static let containerIdentifier = "iCloud.app.niyyah.Niyyah"

    static let recordType = "PrayerSpace"

    /// One page is enough for a UAE-only seed of roughly 150 records, even allowing for the 10 km
    /// index resolution over-fetching. When the seed goes wider this needs a cursor, and the
    /// provider will need to say so rather than silently truncating.
    static let resultsLimit = 200

    enum Field {
        static let name = "name"
        static let kind = "kind"
        /// CloudKit `Location`. Must be marked **Queryable** in the Console or the distance
        /// predicate fails at runtime — the single most likely configuration mistake here.
        static let location = "location"
        static let venue = "venue"
        static let floor = "floor"
        static let countryCode = "country"
        static let source = "source"
        static let sourceRecordID = "sourceRecordID"
        static let sourceLicence = "sourceLicence"
        static let sourceAttribution = "sourceAttribution"
        static let sourceDatasetVersion = "sourceDatasetVersion"
        static let sourceRefreshedAt = "sourceRefreshedAt"
        static let importedAt = "importedAt"
        /// Int64 0/1 rather than a Bool: CloudKit has no boolean type.
        static let isDevelopmentSeed = "isDevelopmentSeed"
    }

    /// How `PrayerSpace.Kind` is stored. A string rather than an ordinal, so inserting a case later
    /// cannot silently reinterpret existing rows.
    enum KindValue {
        static let mosque = "mosque"
        static let musalla = "musalla"
        static let prayerRoom = "prayerRoom"
        static let unknown = "unknown"

        static func string(for kind: PrayerSpace.Kind) -> String {
            switch kind {
            case .mosque: mosque
            case .musalla: musalla
            case .prayerRoom: prayerRoom
            case .unknown: unknown
            }
        }

        /// Unrecognised values become `.unknown` rather than dropping the row: a record written by a
        /// later build that knows a kind this one does not is still a real place to pray.
        static func kind(for string: String?) -> PrayerSpace.Kind {
            switch string {
            case mosque: .mosque
            case musalla: .musalla
            case prayerRoom: .prayerRoom
            default: .unknown
            }
        }
    }
}
