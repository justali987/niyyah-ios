import CloudKit
import CoreLocation
import Foundation

/// The CloudKit-backed store of Rahmah's own prayer spaces.
///
/// **This is the only file in the codebase that imports CloudKit.** Everything above it speaks
/// `PrayerSpaceRepository` and `SeededPrayerSpace`, so replacing CloudKit later means adding a
/// conformance beside this one and changing where it is constructed — nothing in Prayer
/// Intelligence moves.
///
/// ## Nothing here runs in this milestone
///
/// No `AppModel`, app-startup path, view, singleton or global initialiser constructs this type.
/// `CKContainer(identifier:)` is reached inside `candidates(near:radiusMeters:)` rather than stored
/// as a property, so even *holding* an instance touches no CloudKit API: the framework is only
/// entered when somebody actually asks for records. Launching the app makes no CloudKit call of any
/// kind, and cannot, because nothing constructs this.
///
/// The container, the iCloud entitlement and the record-type schema are all still to be created in
/// the Apple Developer portal. Until then this type compiles and is never called — which is the
/// intended state for this milestone.
struct CloudKitPrayerSpaceRepository: PrayerSpaceRepository {

    let containerIdentifier: String

    /// Whether rows imported from a development extract are returned.
    ///
    /// Defaults to false. A development seed exists to exercise the importer, and the default should
    /// be the one that cannot embarrass anybody: if a mirror-derived row ever reaches the production
    /// container by mistake, it stays invisible unless a build deliberately asks for it.
    let includeDevelopmentSeeds: Bool

    init(
        containerIdentifier: String = CloudKitPrayerSpaceSchema.containerIdentifier,
        includeDevelopmentSeeds: Bool = false
    ) {
        self.containerIdentifier = containerIdentifier
        self.includeDevelopmentSeeds = includeDevelopmentSeeds
    }

    func candidates(near coordinates: Coordinates, radiusMeters: Int) async throws -> [SeededPrayerSpace] {
        // Constructed here, not in `init` and not in a stored property, so that merely creating this
        // value enters no CloudKit code path.
        let database = CKContainer(identifier: containerIdentifier).publicCloudDatabase

        let origin = CLLocation(latitude: coordinates.latitude, longitude: coordinates.longitude)

        // `distanceToLocation:fromLocation:` is the only geospatial function CloudKit offers, and it
        // matches records *inside* the circle only — it cannot be negated and cannot be used to find
        // anything outside it. Both substitutions are the documented ones: `%K` for a field name and
        // `%@` for a value. `%f` is not among the substitutions CloudKit supports, so the radius goes
        // in as an NSNumber rather than a float format specifier.
        let predicate = NSPredicate(
            format: "distanceToLocation:fromLocation:(%K,%@) < %@",
            CloudKitPrayerSpaceSchema.Field.location,
            origin,
            NSNumber(value: Double(radiusMeters))
        )

        let query = CKQuery(recordType: CloudKitPrayerSpaceSchema.recordType, predicate: predicate)

        // No `CKLocationSortDescriptor`, deliberately. It exists and is not deprecated, but the
        // location index has a resolution of no less than 10 km, so the server cannot enforce the
        // requested radius and exact distances have to be computed on device regardless. Once they
        // are, sorting is free and deterministic — asking the server to sort as well would add a
        // dependency on behaviour with no documented precision guarantee to buy something already in
        // hand.

        let matched: [(CKRecord.ID, Result<CKRecord, any Error>)]
        do {
            (matched, _) = try await database.records(
                matching: query,
                resultsLimit: CloudKitPrayerSpaceSchema.resultsLimit
            )
        } catch let error as CKError {
            throw Self.mapped(error)
        } catch {
            throw PrayerSpaceRepositoryError.unavailable
        }

        return matched.compactMap { _, result in
            // A per-record failure loses that record, not the search. One unreadable row should not
            // turn a list of nearby prayer spaces into an error screen.
            guard let record = try? result.get() else { return nil }
            guard let seed = Self.seed(from: record) else { return nil }
            if seed.provenance.isDevelopmentSeed && !includeDevelopmentSeeds { return nil }
            return seed
        }
    }

    /// `CKError` carries dozens of codes; the repository's callers can act on two things — try again,
    /// or this build is not set up. Anything else collapses into `unavailable`, because from the
    /// caller's point of view there is nothing else to do about it.
    static func mapped(_ error: CKError) -> PrayerSpaceRepositoryError {
        switch error.code {
        case .badContainer, .missingEntitlement, .invalidArguments, .badDatabase:
            .notConfigured
        default:
            .unavailable
        }
    }

    /// Decodes one record, or nil if it is missing anything the model requires.
    ///
    /// Split out as a static so the field mapping can be reasoned about on its own. It stays in this
    /// file because it is the CloudKit boundary — `CKRecord` must not appear above it.
    static func seed(from record: CKRecord) -> SeededPrayerSpace? {
        typealias Field = CloudKitPrayerSpaceSchema.Field

        guard let location = record[Field.location] as? CLLocation,
              let name = record[Field.name] as? String,
              let sourceRaw = record[Field.source] as? String,
              let source = SeedSource(rawValue: sourceRaw),
              let sourceRecordID = record[Field.sourceRecordID] as? String,
              let licence = record[Field.sourceLicence] as? String,
              let attribution = record[Field.sourceAttribution] as? String,
              let datasetVersion = record[Field.sourceDatasetVersion] as? String,
              let importedAt = record[Field.importedAt] as? Date
        else { return nil }

        let developmentFlag = (record[Field.isDevelopmentSeed] as? Int64) ?? 0

        return SeededPrayerSpace(
            id: record.recordID.recordName,
            name: name,
            kind: CloudKitPrayerSpaceSchema.KindValue.kind(for: record[Field.kind] as? String),
            coordinates: Coordinates(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            ),
            venue: record[Field.venue] as? String,
            floor: record[Field.floor] as? String,
            countryCode: (record[Field.countryCode] as? String ?? "").uppercased(),
            source: source,
            provenance: SeedProvenance(
                sourceRecordID: sourceRecordID,
                sourceLicence: licence,
                sourceAttribution: attribution,
                sourceDatasetVersion: datasetVersion,
                sourceRefreshedAt: record[Field.sourceRefreshedAt] as? Date,
                importedAt: importedAt,
                isDevelopmentSeed: developmentFlag != 0
            )
        )
    }
}
