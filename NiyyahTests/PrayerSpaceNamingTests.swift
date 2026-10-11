import XCTest
@testable import Niyyah

/// Tests for what a prayer space is called on screen.
///
/// The problem these exist for, measured: 858 of Dubai's 1,080 mapped muslim places of worship carry
/// no `name` tag at all, so "Mosque" was not an edge case — it was most rows, and it was the headline
/// the opportunity engine ended up quoting. OpenStreetMap often knows more than `name`, and these pin
/// that nothing beyond what it actually said is ever used.
final class PrayerSpaceNamingTests: XCTestCase {

    private func decodeOne(tags: String) throws -> MusallaPlace {
        let places = try MusallaService.decodePlaces(from: Data("""
        {"elements":[
          {"type":"node","id":1,"lat":25.20,"lon":55.27,"tags":{\(tags)}}
        ]}
        """.utf8))
        return try XCTUnwrap(places.first)
    }

    private func label(tags: String) throws -> (text: String, isProviderName: Bool) {
        MusallaPrayerSpaceProvider.label(for: try decodeOne(tags: tags))
    }

    // MARK: - Name priority

    func testNameBeatsEveryOtherKey() throws {
        let place = try decodeOne(tags: """
        "amenity":"place_of_worship","religion":"muslim",
        "name":"Masjid Aysha","name:en":"Aysha Mosque","name:ar":"مسجد عائشة",
        "official_name":"Aysha Bint Abu Bakr Mosque","short_name":"Aysha","alt_name":"Aisha Masjid"
        """)
        XCTAssertEqual(place.name, "Masjid Aysha")
        XCTAssertTrue(place.hasProviderName)
    }

    func testEachKeyIsUsedWhenTheOnesAboveItAreAbsent() throws {
        // The priority order, walked down one key at a time.
        let cases: [(tags: String, expected: String)] = [
            (#""name:en":"Aysha Mosque","name:ar":"مسجد عائشة","official_name":"O","short_name":"S","alt_name":"A""#,
             "Aysha Mosque"),
            (#""name:ar":"مسجد عائشة","official_name":"O","short_name":"S","alt_name":"A""#,
             "مسجد عائشة"),
            (#""official_name":"Aysha Bint Abu Bakr Mosque","short_name":"S","alt_name":"A""#,
             "Aysha Bint Abu Bakr Mosque"),
            (#""short_name":"Aysha","alt_name":"A""#, "Aysha"),
            (#""alt_name":"Aisha Masjid""#, "Aisha Masjid"),
        ]
        for (tags, expected) in cases {
            let place = try decodeOne(tags: #""amenity":"place_of_worship","religion":"muslim","# + tags)
            XCTAssertEqual(place.name, expected)
            XCTAssertTrue(place.hasProviderName, expected)
        }
    }

    func testArabicOnlyNamesAreRealNames() throws {
        // In the Gulf a place is frequently recorded in one script only. `name:ar` alone is a name,
        // not a missing name.
        let place = try decodeOne(tags: #""amenity":"place_of_worship","religion":"muslim","name:ar":"مسجد النور""#)
        XCTAssertEqual(place.name, "مسجد النور")
        XCTAssertTrue(place.hasProviderName)
    }

    func testBlankAndWhitespaceValuesFallThroughToTheNextKey() throws {
        // OSM contains plenty of `name=" "`. Rendering a blank line is worse than moving on.
        let place = try decodeOne(tags: #""amenity":"place_of_worship","religion":"muslim","name":"   ","name:en":"","name:ar":"مسجد النور""#)
        XCTAssertEqual(place.name, "مسجد النور")
    }

    // MARK: - No name, but an address

    func testAnUnnamedMosqueIsDescribedByItsStreet() throws {
        let result = try label(tags: #""amenity":"place_of_worship","religion":"muslim","addr:street":"Al Wasl Road""#)
        XCTAssertEqual(result.text, "Mosque on Al Wasl Road")
        XCTAssertFalse(result.isProviderName, "a description is not a name, and must not be treated as one")
    }

    func testAnUnnamedMusallaIsDescribedByItsStreet() throws {
        let result = try label(tags: #""place_of_worship":"musalla","addr:street":"Sheikh Zayed Road""#)
        XCTAssertEqual(result.text, "Musalla on Sheikh Zayed Road")
        XCTAssertFalse(result.isProviderName)
    }

    func testAStreetIsIgnoredWhenThePlaceHasARealName() throws {
        // The name is the better thing to show; the street does not get appended to it.
        let result = try label(tags: #""amenity":"place_of_worship","religion":"muslim","name":"Masjid Aysha","addr:street":"Al Wasl Road""#)
        XCTAssertEqual(result.text, "Masjid Aysha")
        XCTAssertTrue(result.isProviderName)
    }

    func testABlankStreetIsNotUsed() throws {
        let result = try label(tags: #""amenity":"place_of_worship","religion":"muslim","addr:street":"  ""#)
        XCTAssertEqual(result.text, "Mosque")
        XCTAssertFalse(result.isProviderName)
    }

    // MARK: - Nothing useful at all

    func testTheGenericMosqueFallbackSurvives() throws {
        let result = try label(tags: #""amenity":"place_of_worship","religion":"muslim""#)
        XCTAssertEqual(result.text, "Mosque")
        XCTAssertFalse(result.isProviderName)
    }

    func testTheGenericMusallaFallbackSurvives() throws {
        let result = try label(tags: #""place_of_worship":"musalla""#)
        XCTAssertEqual(result.text, "Musalla")
        XCTAssertFalse(result.isProviderName)
    }

    func testNothingIsEverInvented() throws {
        // Whatever appears on screen is either a value OSM supplied or the kind of place it is.
        // There is no branch that composes a plausible-sounding mosque name.
        let unnamed = try label(tags: #""amenity":"place_of_worship","religion":"muslim""#)
        let described = try label(tags: #""amenity":"place_of_worship","religion":"muslim","addr:street":"Al Wasl Road""#)
        XCTAssertEqual(unnamed.text, PrayerSpace.genericName(for: .mosque))
        XCTAssertTrue(described.text.contains("Al Wasl Road"), "built only from a tag the source gave")
    }

    // MARK: - It reaches the model the screen renders

    func testTheDistinctionSurvivesIntoPrayerSpace() throws {
        let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)
        let places = try MusallaService.decodePlaces(from: Data("""
        {"elements":[
          {"type":"node","id":1,"lat":25.1980,"lon":55.2744,
           "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Masjid Aysha"}},
          {"type":"node","id":2,"lat":25.1990,"lon":55.2744,
           "tags":{"amenity":"place_of_worship","religion":"muslim","addr:street":"Al Wasl Road"}},
          {"type":"node","id":3,"lat":25.2000,"lon":55.2744,
           "tags":{"amenity":"place_of_worship","religion":"muslim"}}
        ]}
        """.utf8))
        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: origin)

        XCTAssertEqual(spaces.map(\.name), ["Masjid Aysha", "Mosque on Al Wasl Road", "Mosque"])
        XCTAssertEqual(spaces.map(\.hasProviderName), [true, false, false])
        // Only the first should also show a separate "Mosque" type line beneath it; the other two
        // would be repeating themselves.
        XCTAssertEqual(
            spaces.map { $0.hasProviderName && !$0.hasGenericName },
            [true, false, false]
        )
    }

    func testOrderingIsUntouchedByNaming() throws {
        // Naming must not have become a ranking input. Nearest-first still holds regardless of
        // whether a place has a real name, a description or neither.
        let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)
        let places = try MusallaService.decodePlaces(from: Data("""
        {"elements":[
          {"type":"node","id":1,"lat":25.2100,"lon":55.2744,
           "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Furthest Named"}},
          {"type":"node","id":2,"lat":25.1975,"lon":55.2744,
           "tags":{"amenity":"place_of_worship","religion":"muslim"}}
        ]}
        """.utf8))
        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: origin)
        XCTAssertEqual(spaces.map(\.name), ["Mosque", "Furthest Named"], "nearest first, name irrelevant")
    }
}
