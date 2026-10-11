import Foundation

/// One row of a Foursquare OS Places extract, exactly as the dataset spells it.
///
/// Only the columns the seed needs. The dataset carries twenty-odd; social handles, phone numbers
/// and popularity are not a prayer space's business.
struct FoursquareRawPlace: Decodable, Equatable, Sendable {
    let placeID: String
    let name: String?
    let latitude: Double?
    let longitude: Double?
    let address: String?
    let locality: String?
    let country: String?
    let categoryLabels: [String]?
    let dateCreated: String?
    let dateRefreshed: String?
    let dateClosed: String?

    enum CodingKeys: String, CodingKey {
        case placeID = "fsq_place_id"
        case name
        case latitude
        case longitude
        case address
        case locality
        case country
        case categoryLabels = "fsq_category_labels"
        case dateCreated = "date_created"
        case dateRefreshed = "date_refreshed"
        case dateClosed = "date_closed"
    }
}

/// The licence facts that accompany a particular extract, supplied by whoever ran the import.
///
/// Passed in rather than baked into this file, because the attribution and licence text belong to
/// the dataset and change between releases. A build that hardcoded "© 2025 Foursquare Labs, Inc."
/// would keep asserting it long after seeding from a 2026 release.
struct FoursquareDatasetMetadata: Equatable, Sendable {
    /// e.g. `fsq-os-places/2026-08-11`
    let datasetVersion: String
    /// As the dataset's LICENSE declares it, e.g. `Apache-2.0`.
    let licence: String
    /// As the dataset's NOTICE requires it, copied from that file.
    let attribution: String
    let importedAt: Date
    /// True for a development extract. The stale public mirror is only ever this.
    let isDevelopmentSeed: Bool
}

/// Turns Foursquare rows into seed records, or rejects them.
///
/// Entirely pure and entirely free of CloudKit, so every rule below is unit-testable against
/// fixtures without a network or a container. The rules are not guesses: they come from measuring
/// the dataset over Dubai, and each one exists because something in that measurement would
/// otherwise have gone wrong.
enum FoursquareSeedNormaliser {

    // MARK: - Matching rules

    /// Names that mean "a room set aside for prayer", across the spellings the data actually uses.
    ///
    /// `مصلى` and `مصلا` are both present in the Dubai extract; so are "Musalla", "Musallah" and
    /// "Mussalla". `غرفة الصلاة` is the Arabic for prayer room and appears alongside the English in
    /// the same field.
    private static let roomPattern =
        "prayer\\s*room|prayer\\s*hall|prayer\\s*area|musalla|musallah|mussalla"
        + "|multi-?faith|namaz|surau|مصلى|مصلا|غرفة\\s*الصلاة"

    /// An Eid prayer ground, which is not a prayer room.
    ///
    /// These are open-air grounds used twice a year. Someone looking for somewhere to pray Asr on a
    /// Tuesday does not want one, and the Dubai extract is full of them — `مصلى العيد` appears
    /// repeatedly and matches the room pattern above, so it has to be excluded explicitly.
    ///
    /// The word boundary on `eid` matters: without it this also rejects "Zeid", an ordinary Arabic
    /// name.
    private static let eidPattern = "\\beid\\b|\\beid's|عيد"

    /// The dataset's own category for a prayer room.
    ///
    /// Necessary but not sufficient. Measured over Dubai: of 72 prayer rooms, only 32 carry this
    /// category and 36 are filed under `Mosque` despite being named "Prayer Room". Filtering on
    /// category alone finds fewer than half, which is why `qualifies` tests the name as well.
    private static let prayerRoomCategory = "Prayer Room"

    static func matchesRoomName(_ name: String?) -> Bool {
        matches(name, roomPattern)
    }

    static func isEidGround(_ name: String?) -> Bool {
        matches(name, eidPattern)
    }

    static func hasPrayerRoomCategory(_ labels: [String]?) -> Bool {
        (labels ?? []).contains { $0.localizedCaseInsensitiveContains(prayerRoomCategory) }
    }

    /// Whether the dataset files this place as a religious venue at all.
    ///
    /// This is what stops name matching from admitting shops. The Dubai extract contains "Al Musalla
    /// Grocery", "Al Musalla Restaurant", "Musalla Sonapoor" (a pharmacy) and several "Al Musalla
    /// Mobile" phone shops — all of which match the room pattern on their names and none of which is
    /// anywhere to pray. Every one of the 72 genuine prayer rooms measured in Dubai sits under
    /// `Community and Government > Spiritual Center`; the shops sit under Retail and Dining. So the
    /// name is only allowed to speak when the category already agrees this is a religious place.
    private static let spiritualCategory = "Spiritual Center"

    static func hasSpiritualCategory(_ labels: [String]?) -> Bool {
        (labels ?? []).contains { $0.localizedCaseInsensitiveContains(spiritualCategory) }
    }

    private static func matches(_ text: String?, _ pattern: String) -> Bool {
        guard let text, !text.isEmpty else { return false }
        return text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Whether a row belongs in the seed at all.
    ///
    /// Three admissions, narrowest first:
    ///
    /// 1. The dataset's own `Prayer Room` category — the strongest signal there is.
    /// 2. A religious category **and** a prayer-room name. Both, because the category alone misses
    ///    over half of them (36 of Dubai's 72 are filed as `Mosque`) while the name alone lets in
    ///    grocers and phone shops called "Al Musalla".
    /// 3. A prayer-room name on a row with no categories at all. Permissive on purpose: an uncategorised
    ///    row tells us nothing to contradict its name, and the alternative is discarding real places
    ///    for a missing field.
    ///
    /// Eid grounds are removed first, and a row the source has marked closed never reaches here —
    /// see `normalise`.
    static func qualifies(_ raw: FoursquareRawPlace) -> Bool {
        guard !isEidGround(raw.name) else { return false }
        if hasPrayerRoomCategory(raw.categoryLabels) { return true }
        guard matchesRoomName(raw.name) else { return false }
        let hasNoCategories = (raw.categoryLabels ?? []).isEmpty
        return hasSpiritualCategory(raw.categoryLabels) || hasNoCategories
    }

    // MARK: - Classification

    /// What sort of space this is.
    ///
    /// The structured category wins where it is present, following the same principle the OSM
    /// provider already applies: a field the source filled in deliberately beats a word in a name.
    /// So "Ibn Battuta Mosque", categorised `Prayer Room` and sitting inside a shopping mall, is a
    /// `.prayerRoom` — which is what it is.
    ///
    /// Where the category says nothing, the name decides between a musalla and a mosque, and
    /// anything unmatched falls to `.mosque` rather than `.unknown`: a row only reaches here because
    /// `qualifies` admitted it, so it is a place of prayer of some kind, and `.unknown` would be
    /// less true than `.mosque`.
    static func kind(for raw: FoursquareRawPlace) -> PrayerSpace.Kind {
        if hasPrayerRoomCategory(raw.categoryLabels) { return .prayerRoom }
        let name = raw.name ?? ""
        if matches(name, "prayer\\s*room|prayer\\s*hall|prayer\\s*area|multi-?faith|غرفة\\s*الصلاة") {
            return .prayerRoom
        }
        if matches(name, "musalla|musallah|mussalla|مصلى|مصلا|surau") { return .musalla }
        return .mosque
    }

    // MARK: - Floor hints

    /// Ordered longest-and-most-specific first, because "5th Floor" must not be read as a bare
    /// level number and "Lower Ground Floor" must not be truncated to "Ground Floor".
    ///
    /// Every pattern here earns its place from a real row: `Dubai Mall, Ice Rink Corridor, L3`,
    /// `Dubai Mall Level 3`, `5th Floor, Thomson Reuters Building`, `SAP MENA Prayer Room on 16th
    /// Floor`, `ES Hospital Prayer Room (1st Floor)`, `Emaar Square Mosque (Ground Floor)`,
    /// `Mezzanine Floor, Pearl City Hotel`.
    private static let floorPatterns = [
        "\\b(?:lower|upper)\\s+ground\\s+floor\\b",
        "\\b(?:ground|mezzanine|basement)\\s+floor\\b",
        "\\b\\d{1,2}(?:st|nd|rd|th)\\s+floor\\b",
        "\\bfloor\\s+\\d{1,2}\\b",
        "\\blevel\\s+\\d{1,2}\\b",
        "\\bL\\d{1,2}\\b",
    ]

    /// A floor as the source expressed it, or nil.
    ///
    /// A hint, not a fact: it is scraped out of a free-text field somebody typed years ago. It is
    /// worth having anyway — "Level 3" turns a pin on a map into a place you can actually walk to —
    /// but it is never presented as confirmed, because nothing here confirms it.
    static func floorHint(name: String?, address: String?) -> String? {
        for source in [address, name] {
            guard let source, !source.isEmpty else { continue }
            for pattern in floorPatterns {
                if let range = source.range(of: pattern, options: [.regularExpression, .caseInsensitive]) {
                    return String(source[range]).trimmingCharacters(in: .whitespaces)
                }
            }
        }
        return nil
    }

    // MARK: - Venue

    /// The building the space sits inside, taken from the first part of the address that is not
    /// itself a floor.
    ///
    /// `Ibn Battuta Mall` gives "Ibn Battuta Mall". `5th Floor, Thomson Reuters Building` gives
    /// "Thomson Reuters Building", not "5th Floor" — which is why the floor components are dropped
    /// first rather than the first component being taken blindly.
    static func venue(from address: String?) -> String? {
        guard let address, !address.isEmpty else { return nil }
        let components = address
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        for component in components {
            let isFloorOnly = floorPatterns.contains { pattern in
                guard let range = component.range(of: pattern, options: [.regularExpression, .caseInsensitive])
                else { return false }
                return String(component[range]).count == component.count
            }
            if !isFloorOnly { return component }
        }
        return nil
    }

    // MARK: - Dates

    /// Parses the dataset's `YYYY-MM-DD` day strings in UTC.
    ///
    /// Hand-rolled rather than via a shared `DateFormatter`, which is neither `Sendable` nor cheap
    /// to build per row.
    static func date(fromISODay string: String?) -> Date? {
        guard let string, string.count >= 10 else { return nil }
        let parts = string.prefix(10).split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day)
        else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar.date(from: components)
    }

    // MARK: - Normalisation

    /// The stable identifier prefix. Source-qualified so a second dataset cannot collide with a
    /// Foursquare id, and stable across re-imports so a later release updates rows instead of
    /// duplicating them.
    static let identifierPrefix = "fsq_"

    static func identifier(forPlaceID placeID: String) -> String {
        identifierPrefix + placeID
    }

    /// One row in, one seed record out — or nil, with the reason being one of the rules above.
    ///
    /// Rejects, in order: a row the source has marked closed, a row with no usable coordinate, and a
    /// row that does not qualify as a prayer space. The closed check comes first because a closed
    /// row should never be reasoned about further: the Dubai extract's one `date_closed` row is a
    /// Russian-language joke listing filed as a Spiritual Center, and it must not reach a user
    /// whatever else it looks like.
    static func normalise(
        _ raw: FoursquareRawPlace,
        dataset: FoursquareDatasetMetadata
    ) -> SeededPrayerSpace? {
        if let closed = raw.dateClosed, !closed.isEmpty { return nil }

        guard let latitude = raw.latitude, let longitude = raw.longitude,
              latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude)
        else { return nil }

        guard qualifies(raw) else { return nil }

        let trimmedName = (raw.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedKind = kind(for: raw)
        let fallbackName = resolvedKind == .mosque
            ? String(localized: "Mosque")
            : String(localized: "Prayer room")

        return SeededPrayerSpace(
            id: identifier(forPlaceID: raw.placeID),
            name: trimmedName.isEmpty ? fallbackName : trimmedName,
            kind: resolvedKind,
            coordinates: Coordinates(latitude: latitude, longitude: longitude),
            venue: venue(from: raw.address),
            floor: floorHint(name: raw.name, address: raw.address),
            countryCode: (raw.country ?? "").uppercased(),
            source: .foursquare,
            provenance: SeedProvenance(
                sourceRecordID: raw.placeID,
                sourceLicence: dataset.licence,
                sourceAttribution: dataset.attribution,
                sourceDatasetVersion: dataset.datasetVersion,
                sourceRefreshedAt: date(fromISODay: raw.dateRefreshed),
                importedAt: dataset.importedAt,
                isDevelopmentSeed: dataset.isDevelopmentSeed
            )
        )
    }

    /// A whole extract, optionally restricted to certain countries.
    ///
    /// `countryCodes` is how v1 stays UAE-only without that being written into the rules: pass
    /// `["AE"]` for the first seed, pass nil when the seed goes wider.
    static func normalise(
        _ raws: [FoursquareRawPlace],
        dataset: FoursquareDatasetMetadata,
        countryCodes: Set<String>? = nil
    ) -> [SeededPrayerSpace] {
        raws.compactMap { raw in
            guard let seed = normalise(raw, dataset: dataset) else { return nil }
            if let countryCodes, !countryCodes.contains(seed.countryCode) { return nil }
            return seed
        }
    }

    /// Decodes newline-delimited JSON, the shape the extract step emits.
    ///
    /// Skips unparseable lines rather than failing the whole file: one malformed row in a
    /// ten-thousand-row extract should cost that row, not the import.
    static func decodeNDJSON(_ text: String) -> [FoursquareRawPlace] {
        let decoder = JSONDecoder()
        return text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .compactMap { line in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return nil }
                return try? decoder.decode(FoursquareRawPlace.self, from: data)
            }
    }
}
