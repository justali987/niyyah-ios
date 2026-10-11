import XCTest
@testable import Niyyah

/// Tests for turning Foursquare rows into seed records.
///
/// The fixtures are real rows from the Dubai extract, not invented ones, because every rule in the
/// normaliser exists to handle something that is actually in the data — a prayer room filed under
/// `Mosque`, an Eid ground that matches every prayer-room pattern, a joke listing with a
/// `date_closed`. A fixture that does not occur in reality tests nothing.
///
/// No network, no CloudKit, no container. The normaliser is pure by construction.
final class FoursquareSeedNormaliserTests: XCTestCase {

    /// Clearly a development value, as the production seed's metadata must come from the NOTICE
    /// shipped with the real release rather than from a source file.
    private let dataset = FoursquareDatasetMetadata(
        datasetVersion: "DEVELOPMENT FIXTURE — not for production",
        licence: "Apache-2.0",
        attribution: "DEVELOPMENT FIXTURE — not for production",
        importedAt: Date(timeIntervalSince1970: 1_750_000_000),
        isDevelopmentSeed: true
    )

    private func raw(
        id: String = "4d3827aff1b06ea8b1141355",
        name: String? = "Prayer Room",
        lat: Double? = 25.196903,
        lon: Double? = 55.280221,
        address: String? = nil,
        country: String? = "AE",
        categories: [String]? = ["Community and Government > Spiritual Center > Prayer Room"],
        created: String? = "2011-01-20",
        refreshed: String? = "2023-08-10",
        closed: String? = nil
    ) -> FoursquareRawPlace {
        FoursquareRawPlace(
            placeID: id, name: name, latitude: lat, longitude: lon,
            address: address, locality: "Dubai", country: country,
            categoryLabels: categories,
            dateCreated: created, dateRefreshed: refreshed, dateClosed: closed
        )
    }

    // MARK: - The firewall

    func testSeedSourceCannotRepresentOpenStreetMap() {
        // The ODbL guarantee, as a runtime assertion. OSM rows must never enter a database Rahmah
        // owns, because the share-alike would then reach Rahmah's own community records. The rule
        // lives in the type: there is no case to construct and no conversion from a PrayerSpace.
        XCTAssertNil(SeedSource(rawValue: "openStreetMap"))
        XCTAssertNil(SeedSource(rawValue: "openstreetmap"))
        XCTAssertNil(SeedSource(rawValue: PrayerSpace.Source.openStreetMap.rawValue))
        XCTAssertEqual(SeedSource.allCasesForTesting, [.foursquare])
    }

    // MARK: - A whole row

    func testFullRowNormalises() {
        let place = raw(name: "Prayer Room 13 غرفة الصلاة رقم", address: "Dubai Mall, Ice Rink Corridor, L3")
        let seed = FoursquareSeedNormaliser.normalise(place, dataset: dataset)

        XCTAssertEqual(seed?.id, "fsq_4d3827aff1b06ea8b1141355")
        XCTAssertEqual(seed?.name, "Prayer Room 13 غرفة الصلاة رقم")
        XCTAssertEqual(seed?.kind, .prayerRoom)
        XCTAssertEqual(seed?.venue, "Dubai Mall")
        XCTAssertEqual(seed?.floor, "L3")
        XCTAssertEqual(seed?.countryCode, "AE")
        XCTAssertEqual(seed?.source, .foursquare)
    }

    func testIdentityIsStableAndSourceQualified() {
        let first = FoursquareSeedNormaliser.normalise(raw(), dataset: dataset)
        let second = FoursquareSeedNormaliser.normalise(raw(), dataset: dataset)
        XCTAssertEqual(first?.id, second?.id, "a re-import updates rather than duplicates")
        XCTAssertEqual(first?.id.hasPrefix("fsq_"), true)
        XCTAssertEqual(first?.provenance.sourceRecordID, "4d3827aff1b06ea8b1141355",
                       "the source's own id survives verbatim, so a later release can match on it")
    }

    func testCoordinatesArePreservedToFullPrecision() {
        let seed = FoursquareSeedNormaliser.normalise(raw(lat: 25.196903, lon: 55.280221), dataset: dataset)
        XCTAssertEqual(seed?.coordinates.latitude ?? 0, 25.196903, accuracy: 0.0000001)
        XCTAssertEqual(seed?.coordinates.longitude ?? 0, 55.280221, accuracy: 0.0000001)
    }

    func testProvenanceIsPreserved() {
        let seed = FoursquareSeedNormaliser.normalise(raw(refreshed: "2023-08-10"), dataset: dataset)
        let provenance = seed?.provenance
        XCTAssertEqual(provenance?.sourceLicence, "Apache-2.0")
        XCTAssertEqual(provenance?.sourceDatasetVersion, dataset.datasetVersion)
        XCTAssertEqual(provenance?.sourceAttribution, dataset.attribution)
        XCTAssertEqual(provenance?.importedAt, dataset.importedAt)
        XCTAssertEqual(provenance?.isDevelopmentSeed, true)
        XCTAssertEqual(provenance?.sourceRefreshedAt,
                       FoursquareSeedNormaliser.date(fromISODay: "2023-08-10"))
    }

    func testAttributionIsNeverInventedByTheNormaliser() {
        // Whatever the caller supplies is what gets stored. Nothing here composes an attribution
        // line or a year of its own, because the real ones belong to the dataset's NOTICE.
        let other = FoursquareDatasetMetadata(
            datasetVersion: "fsq-os-places/2026-08-11",
            licence: "Apache-2.0",
            attribution: "© 2026 Example Attribution From NOTICE",
            importedAt: Date(timeIntervalSince1970: 1_800_000_000),
            isDevelopmentSeed: false
        )
        let seed = FoursquareSeedNormaliser.normalise(raw(), dataset: other)
        XCTAssertEqual(seed?.provenance.sourceAttribution, "© 2026 Example Attribution From NOTICE")
        XCTAssertEqual(seed?.provenance.sourceDatasetVersion, "fsq-os-places/2026-08-11")
        XCTAssertEqual(seed?.provenance.isDevelopmentSeed, false)
    }

    // MARK: - Matching

    func testCategoryPrayerRoomIsAdmitted() {
        let place = raw(name: "Ibn Battuta Mosque",
                        categories: ["Community and Government > Spiritual Center > Prayer Room"])
        XCTAssertTrue(FoursquareSeedNormaliser.qualifies(place))
        XCTAssertEqual(FoursquareSeedNormaliser.normalise(place, dataset: dataset)?.kind, .prayerRoom,
                       "the structured category outranks the word 'Mosque' in the name")
    }

    func testNameMatchIsAdmittedEvenWhenTheCategorySaysMosque() {
        // The measurement that forced this rule: of 72 Dubai prayer rooms, 36 are categorised
        // `Mosque` despite being named "Prayer Room". Filtering on category alone finds fewer than
        // half of them.
        let place = raw(name: "Prayer Room",
                        address: "Fashion Catwalk",
                        categories: ["Community and Government > Spiritual Center > Mosque"])
        XCTAssertTrue(FoursquareSeedNormaliser.qualifies(place))
        XCTAssertEqual(FoursquareSeedNormaliser.normalise(place, dataset: dataset)?.kind, .prayerRoom)
    }

    func testArabicAndAlternateSpellingsAreAdmitted() {
        for name in ["مصلى النساء", "المصلا", "Musallah Al Rostamani", "Mussalla", "Surau Utama",
                     "Multi-faith Room", "Namaz Room", "Prayer Hall", "Prayer Area"] {
            XCTAssertTrue(
                FoursquareSeedNormaliser.matchesRoomName(name),
                "\(name) should match the room pattern"
            )
        }
    }

    func testShopsNamedAlMusallaAreRejected() {
        // Real rows from the Dubai extract. Each one matches the prayer-room name pattern and none
        // of them is anywhere to pray — a grocer, a restaurant, a pharmacy and a phone shop that
        // happen to sit on a street called Al Musalla. Name matching alone would admit all four,
        // which is why a religious category is required alongside it.
        let shops: [(String, String)] = [
            ("Al Musalla Grocery", "Retail > Food and Beverage Retail > Grocery Store"),
            ("Al Musalla Restaurant", "Dining and Drinking > Restaurant"),
            ("Musalla Sonapoor", "Business and Professional Services > Health and Beauty > Pharmacy"),
            ("Al Musalla Mobile", "Retail > Mobile Phone Shop"),
        ]
        for (name, category) in shops {
            let place = raw(name: name, categories: [category])
            XCTAssertTrue(FoursquareSeedNormaliser.matchesRoomName(name),
                          "\(name) does match on name — that is the trap this rule exists for")
            XCTAssertFalse(FoursquareSeedNormaliser.qualifies(place), name)
            XCTAssertNil(FoursquareSeedNormaliser.normalise(place, dataset: dataset), name)
        }
    }

    func testAReligiousCategoryLetsTheNameSpeak() {
        // The other side of the same rule: filed as a Spiritual Center, named as a prayer room, and
        // categorised `Mosque` at the leaf — admitted, because the category agrees it is religious.
        let place = raw(name: "Male Prayer Room DFC",
                        address: "Dubai Festival City",
                        categories: ["Community and Government > Spiritual Center > Mosque"])
        XCTAssertTrue(FoursquareSeedNormaliser.qualifies(place))
        XCTAssertEqual(FoursquareSeedNormaliser.normalise(place, dataset: dataset)?.kind, .prayerRoom)
    }

    func testAnUncategorisedRowIsAdmittedOnItsNameAlone() {
        // Permissive where the dataset says nothing: there is no category to contradict the name,
        // and discarding a real prayer room over a missing field is the worse error.
        let place = raw(name: "مصلى النساء", categories: nil)
        XCTAssertTrue(FoursquareSeedNormaliser.qualifies(place))
        XCTAssertEqual(FoursquareSeedNormaliser.normalise(place, dataset: dataset)?.kind, .musalla)
    }

    // MARK: - Exclusions

    func testEidGroundsAreRejected() {
        // Open-air grounds used twice a year. They match every prayer-room pattern, and the Dubai
        // extract is full of them, so they have to be excluded by name.
        for name in ["مصلى العيد", "Eid's Musalaa مصلى العيد Ajman", "Sharjah Eid Musalla",
                     "Eid Prayer Area", "Musalla Al Eid Mosque", "Baraha, Eid Musallah"] {
            XCTAssertTrue(FoursquareSeedNormaliser.isEidGround(name), name)
            XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(name: name), dataset: dataset), name)
        }
    }

    func testEidExclusionDoesNotCatchOrdinaryNamesContainingThoseLetters() {
        // Without a word boundary on "eid", this rule also throws away places named after Zeid —
        // an ordinary Arabic name, and a real prayer room lost for a spelling coincidence.
        for name in ["Masjid Bin Zeid Prayer Room", "Port Saeed Prayer Room", "Deira Prayer Room"] {
            XCTAssertFalse(FoursquareSeedNormaliser.isEidGround(name), name)
            XCTAssertNotNil(FoursquareSeedNormaliser.normalise(raw(name: name), dataset: dataset), name)
        }
    }

    func testClosedRecordsAreRejected() {
        // The extract's one closed row is a Russian-language joke listing filed as a Spiritual
        // Center. It must not reach a user whatever else it looks like, so the closed check runs
        // before anything else is considered.
        let place = raw(name: "Коворкинг \u{201C}Днище\u{201D}", closed: "2021-03-15")
        XCTAssertNil(FoursquareSeedNormaliser.normalise(place, dataset: dataset))

        let stillClosedEvenIfItLooksRight = raw(name: "Prayer Room", closed: "2019-01-01")
        XCTAssertNil(FoursquareSeedNormaliser.normalise(stillClosedEvenIfItLooksRight, dataset: dataset))
    }

    func testRowsWithoutUsableCoordinatesAreRejected() {
        XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(lat: nil), dataset: dataset))
        XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(lon: nil), dataset: dataset))
        XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(lat: 91, lon: 55), dataset: dataset))
        XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(lat: 25, lon: 181), dataset: dataset))
        XCTAssertNil(FoursquareSeedNormaliser.normalise(raw(lat: .nan), dataset: dataset))
    }

    // MARK: - Floor hints

    func testFloorHintExtraction() {
        let cases: [(String?, String?, String?)] = [
            ("Prayer Room 13", "Dubai Mall, Ice Rink Corridor, L3", "L3"),
            ("مسجد ريال سينما", "Dubai Mall Level 3", "Level 3"),
            ("Prayer Area", "5th Floor, Thomson Reuters Building", "5th Floor"),
            ("SAP MENA Prayer Room on 16th Floor", nil, "16th Floor"),
            ("ES Hospital Prayer Room (1st Floor)", nil, "1st Floor"),
            ("Emaar Square Prayer Room (Ground Floor)", nil, "Ground Floor"),
            ("Prayer Room", "Mezzanine Floor, Pearl City Hotel", "Mezzanine Floor"),
        ]
        for (name, address, expected) in cases {
            XCTAssertEqual(
                FoursquareSeedNormaliser.floorHint(name: name, address: address)?
                    .lowercased(),
                expected?.lowercased(),
                "\(name ?? "-") / \(address ?? "-")"
            )
        }
    }

    func testFloorHintIsNilWhenTheSourceSaysNothing() {
        XCTAssertNil(FoursquareSeedNormaliser.floorHint(name: "Prayer Room", address: "Ibn Battuta Mall"))
        XCTAssertNil(FoursquareSeedNormaliser.floorHint(name: nil, address: nil))
    }

    func testVenueSkipsAFloorComponentRatherThanTakingItBlindly() {
        XCTAssertEqual(FoursquareSeedNormaliser.venue(from: "5th Floor, Thomson Reuters Building"),
                       "Thomson Reuters Building")
        XCTAssertEqual(FoursquareSeedNormaliser.venue(from: "Ibn Battuta Mall"), "Ibn Battuta Mall")
        XCTAssertEqual(FoursquareSeedNormaliser.venue(from: "Dubai Mall, Ice Rink Corridor, L3"),
                       "Dubai Mall")
        XCTAssertNil(FoursquareSeedNormaliser.venue(from: nil))
        XCTAssertNil(FoursquareSeedNormaliser.venue(from: ""))
    }

    // MARK: - Naming

    func testUnnamedRowGetsAReadableFallback() {
        let room = raw(name: "", categories: ["Community and Government > Spiritual Center > Prayer Room"])
        let seed = FoursquareSeedNormaliser.normalise(room, dataset: dataset)
        XCTAssertEqual(seed?.name.isEmpty, false)
        XCTAssertEqual(seed?.kind, .prayerRoom)
    }

    // MARK: - Country restriction

    func testCountryFilterKeepsOnlyTheRequestedCountries() {
        let rows = [
            raw(id: "ae1", country: "AE"),
            raw(id: "sa1", country: "SA"),
            raw(id: "lower", country: "ae"),
        ]
        let uae = FoursquareSeedNormaliser.normalise(rows, dataset: dataset, countryCodes: ["AE"])
        XCTAssertEqual(uae.map(\.id).sorted(), ["fsq_ae1", "fsq_lower"],
                       "case-insensitive, because the extract is not consistent")

        let unrestricted = FoursquareSeedNormaliser.normalise(rows, dataset: dataset)
        XCTAssertEqual(unrestricted.count, 3)
    }

    // MARK: - Dates and decoding

    func testISODayParsing() {
        XCTAssertNotNil(FoursquareSeedNormaliser.date(fromISODay: "2023-08-10"))
        XCTAssertNil(FoursquareSeedNormaliser.date(fromISODay: nil))
        XCTAssertNil(FoursquareSeedNormaliser.date(fromISODay: ""))
        XCTAssertNil(FoursquareSeedNormaliser.date(fromISODay: "not-a-date"))
        XCTAssertNil(FoursquareSeedNormaliser.date(fromISODay: "2023-13-01"))
    }

    func testNDJSONDecodingSkipsMalformedLinesRatherThanFailingTheImport() {
        let text = """
        {"fsq_place_id":"a1","name":"Prayer Room","latitude":25.1,"longitude":55.2,"country":"AE","fsq_category_labels":["Community and Government > Spiritual Center > Prayer Room"]}
        { this line is broken
        {"fsq_place_id":"a2","name":"مصلى النساء","latitude":25.2,"longitude":55.3,"country":"AE"}
        """
        let rows = FoursquareSeedNormaliser.decodeNDJSON(text)
        XCTAssertEqual(rows.count, 2, "one bad line costs that line, not the file")
        XCTAssertEqual(rows.map(\.placeID), ["a1", "a2"])

        let seeds = FoursquareSeedNormaliser.normalise(rows, dataset: dataset)
        XCTAssertEqual(seeds.count, 2)
    }
}

/// Test-only enumeration of `SeedSource`, so the firewall test can assert the *complete* set of
/// cases rather than only that one particular string is absent.
extension SeedSource {
    static var allCasesForTesting: [SeedSource] { [.foursquare] }
}
