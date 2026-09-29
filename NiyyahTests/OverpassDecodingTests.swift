import XCTest
@testable import Niyyah

/// Fixture tests for decoding Overpass responses across all three OSM element types.
///
/// The JSON here is the shape Overpass actually returns for `out center` — a node carries top-level
/// `lat`/`lon`, a way or relation carries a nested `center`. That difference is the whole reason
/// widening the query alone would have achieved nothing: every way would have decoded perfectly and
/// then been dropped for having no `lat`.
///
/// No network. `decodePlaces(from:)` exists as a separate entry point precisely so this can be
/// tested against bytes.
final class OverpassDecodingTests: XCTestCase {

    private func decode(_ json: String) throws -> [MusallaPlace] {
        try MusallaService.decodePlaces(from: Data(json.utf8))
    }

    // MARK: - Coordinate resolution, one path per element shape

    func testNodeUsesItsOwnCoordinates() throws {
        let places = try decode("""
        {"elements":[
          {"type":"node","id":1,"lat":25.20,"lon":55.27,
           "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Node Mosque"}}
        ]}
        """)
        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places[0].coordinates.latitude, 25.20, accuracy: 0.0001)
        XCTAssertEqual(places[0].coordinates.longitude, 55.27, accuracy: 0.0001)
        XCTAssertEqual(places[0].elementType, .node)
    }

    func testWayUsesItsCentre() throws {
        // The case that was silently lost. Two thirds of religion=muslim objects in OSM are ways.
        let places = try decode("""
        {"elements":[
          {"type":"way","id":2,"center":{"lat":25.21,"lon":55.28},
           "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Khadri Masjid"}}
        ]}
        """)
        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places[0].coordinates.latitude, 25.21, accuracy: 0.0001)
        XCTAssertEqual(places[0].elementType, .way)
        XCTAssertEqual(places[0].name, "Khadri Masjid")
    }

    func testRelationUsesItsCentre() throws {
        let places = try decode("""
        {"elements":[
          {"type":"relation","id":3,"center":{"lat":25.22,"lon":55.29},
           "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Relation Mosque"}}
        ]}
        """)
        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places[0].coordinates.longitude, 55.29, accuracy: 0.0001)
        XCTAssertEqual(places[0].elementType, .relation)
    }

    func testDirectCoordinatesWinOverACentreWhenBothArePresent() throws {
        let places = try decode("""
        {"elements":[
          {"type":"node","id":4,"lat":25.30,"lon":55.30,"center":{"lat":1.0,"lon":1.0},
           "tags":{"amenity":"place_of_worship","religion":"muslim"}}
        ]}
        """)
        XCTAssertEqual(places[0].coordinates.latitude, 25.30, accuracy: 0.0001)
    }

    func testElementWithNeitherCoordinateSourceIsDiscarded() throws {
        // Dropped rather than guessed at: we compute no geometry of our own.
        let places = try decode("""
        {"elements":[
          {"type":"way","id":5,"tags":{"amenity":"place_of_worship","religion":"muslim"}},
          {"type":"node","id":6,"lat":25.20,"lon":55.27,"tags":{"amenity":"place_of_worship"}}
        ]}
        """)
        XCTAssertEqual(places.count, 1, "the way without any coordinate is dropped")
        XCTAssertEqual(places[0].osmID, 6)
    }

    // MARK: - Identity

    func testIdsCannotCollideAcrossElementTypes() throws {
        // OSM ids are unique only within a type. Node 123 and way 123 are different objects, and
        // before this milestone both would have produced the same identifier.
        let places = try decode("""
        {"elements":[
          {"type":"node","id":123,"lat":25.20,"lon":55.27,"tags":{"name":"As a node"}},
          {"type":"way","id":123,"center":{"lat":25.21,"lon":55.28},"tags":{"name":"As a way"}},
          {"type":"relation","id":123,"center":{"lat":25.22,"lon":55.29},"tags":{"name":"As a relation"}}
        ]}
        """)
        XCTAssertEqual(places.count, 3)
        XCTAssertEqual(Set(places.map(\.id)).count, 3, "three distinct identifiers")
        XCTAssertEqual(places.map(\.id), ["node:123", "way:123", "relation:123"])

        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: Coordinates(latitude: 25.20, longitude: 55.27))
        XCTAssertEqual(Set(spaces.map(\.id)).count, 3, "and they stay distinct through normalisation")
        XCTAssertTrue(spaces.allSatisfy { $0.id.hasPrefix("osm:") })
    }

    // MARK: - Classification survives every element type

    func testMusallaClassificationAcrossAllElementTypes() throws {
        let places = try decode("""
        {"elements":[
          {"type":"node","id":1,"lat":25.20,"lon":55.27,"tags":{"place_of_worship":"musalla"}},
          {"type":"way","id":2,"center":{"lat":25.21,"lon":55.28},"tags":{"place_of_worship":"musalla"}},
          {"type":"relation","id":3,"center":{"lat":25.22,"lon":55.29},"tags":{"place_of_worship":"musalla"}}
        ]}
        """)
        XCTAssertEqual(places.count, 3)
        XCTAssertTrue(places.allSatisfy(\.isDedicatedMusalla))

        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: Coordinates(latitude: 25.20, longitude: 55.27))
        XCTAssertTrue(spaces.allSatisfy { $0.kind == .musalla })
    }

    func testMosqueClassificationAcrossAllElementTypes() throws {
        let places = try decode("""
        {"elements":[
          {"type":"node","id":1,"lat":25.20,"lon":55.27,"tags":{"amenity":"place_of_worship","religion":"muslim"}},
          {"type":"way","id":2,"center":{"lat":25.21,"lon":55.28},"tags":{"amenity":"place_of_worship","religion":"muslim"}},
          {"type":"relation","id":3,"center":{"lat":25.22,"lon":55.29},"tags":{"amenity":"place_of_worship","religion":"muslim"}}
        ]}
        """)
        XCTAssertFalse(places.contains(where: \.isDedicatedMusalla))

        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: Coordinates(latitude: 25.20, longitude: 55.27))
        XCTAssertTrue(spaces.allSatisfy { $0.kind == .mosque })
    }

    func testUntaggedElementFallsBackToAReadableName() throws {
        let places = try decode("""
        {"elements":[
          {"type":"way","id":7,"center":{"lat":25.21,"lon":55.28},"tags":{"place_of_worship":"musalla"}},
          {"type":"way","id":8,"center":{"lat":25.22,"lon":55.29},"tags":{"amenity":"place_of_worship","religion":"muslim"}}
        ]}
        """)
        XCTAssertFalse(places[0].name.isEmpty)
        XCTAssertFalse(places[1].name.isEmpty)
        XCTAssertNotEqual(places[0].name, places[1].name, "a musalla and a mosque fall back differently")
    }

    // MARK: - Ordering still holds once the types are mixed

    func testNearestFirstSurvivesMixedElementTypes() throws {
        let origin = Coordinates(latitude: 25.1972, longitude: 55.2744)
        let places = try decode("""
        {"elements":[
          {"type":"relation","id":3,"center":{"lat":25.2500,"lon":55.3300},"tags":{"name":"Furthest"}},
          {"type":"node","id":1,"lat":25.2100,"lon":55.2900,"tags":{"name":"Middle"}},
          {"type":"way","id":2,"center":{"lat":25.1980,"lon":55.2750},"tags":{"name":"Nearest"}}
        ]}
        """)
        let spaces = MusallaPrayerSpaceProvider.normalise(places, from: origin)
        XCTAssertEqual(spaces.map(\.name), ["Nearest", "Middle", "Furthest"])
        XCTAssertLessThan(spaces[0].straightLineDistanceMeters, spaces[1].straightLineDistanceMeters)
        XCTAssertLessThan(spaces[1].straightLineDistanceMeters, spaces[2].straightLineDistanceMeters)
    }

    func testAnUnknownElementTypeIsIgnoredRatherThanCrashing() throws {
        let places = try decode("""
        {"elements":[
          {"type":"area","id":9,"lat":25.20,"lon":55.27,"tags":{"name":"Not a thing we asked for"}},
          {"type":"node","id":10,"lat":25.20,"lon":55.27,"tags":{"name":"Fine"}}
        ]}
        """)
        XCTAssertEqual(places.map(\.name), ["Fine"])
    }
}
