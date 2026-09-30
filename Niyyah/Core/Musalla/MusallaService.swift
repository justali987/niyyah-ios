import Foundation

enum MusallaServiceError: Error {
    case invalidResponse
}

/// One mapped mosque or dedicated musalla (prayer room) near a point.
struct MusallaPlace: Identifiable, Sendable {

    /// Which kind of OSM object this came from. Carried because OSM ids are only unique *within* a
    /// type: node 123 and way 123 are different objects in different places.
    enum ElementType: String, Sendable {
        case node, way, relation
    }

    let elementType: ElementType
    let osmID: Int64
    let name: String
    let coordinates: Coordinates
    /// True for a dedicated `place_of_worship=musalla` tag (the mall/office/airport prayer rooms the
    /// BD notes specifically flagged as under-mapped); false for a full mosque.
    let isDedicatedMusalla: Bool
    var distanceMeters: Double = 0

    /// Type-qualified, because the bare number is not unique. Two objects sharing an id across types
    /// would previously have collided in any `ForEach` over these places — latent while the query
    /// returned nodes alone, and a real bug the moment it stopped.
    var id: String { "\(elementType.rawValue):\(osmID)" }
}

/// Finds nearby mosques and musallas from OpenStreetMap via the free, key-less Overpass API — no
/// Google Places billing account needed. Coverage is genuinely uneven (it's volunteer-mapped data),
/// which the UI states plainly rather than implying completeness.
actor MusallaService {
    static let shared = MusallaService()

    private let endpoint = URL(string: "https://overpass-api.de/api/interpreter")!

    func nearby(coordinates: Coordinates, radiusMeters: Int = 3000) async throws -> [MusallaPlace] {
        let lat = coordinates.latitude
        let lon = coordinates.longitude
        // `nwr` matches nodes, ways and relations. It was `node` alone, which sounded harmless and
        // was not: a mosque with a mapped building outline is a *way*, and two thirds of
        // `religion=muslim` objects in OSM worldwide are ways. Measured at this same radius in
        // central Dubai, the node-only form returned 3 places where these identical tags match 25 —
        // twelve per cent — silently omitting Khadri Masjid, Al Qasimi Mosque and four others.
        //
        // The tags themselves are unchanged. This widens which OSM object types are considered, not
        // what counts as a place to pray.
        let query = """
        [out:json][timeout:25];
        (
          nwr["amenity"="place_of_worship"]["religion"="muslim"](around:\(radiusMeters),\(lat),\(lon));
          nwr["place_of_worship"="musalla"](around:\(radiusMeters),\(lat),\(lon));
        );
        out center 60;
        """

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        // The public Overpass instance returns 406 for requests without a descriptive User-Agent —
        // confirmed by hand before writing this; not optional.
        request.setValue("Niyyah-iOS/1.0 (github.com/justali987/niyyah-ios)", forHTTPHeaderField: "User-Agent")
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        request.httpBody = "data=\(encodedQuery)".data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.validateStatus(of: response)
        return try Self.decodePlaces(from: data)
    }

    /// Rejects a response the body of which is not going to be prayer spaces.
    ///
    /// The status used to be discarded — `let (data, _)` — and that single underscore cost a real
    /// diagnosis. Overpass throttles per IP and answers 429, 503 or 504 with an HTML or plain-text
    /// body; that body went straight into `JSONDecoder`, threw a decoding error, and surfaced to the
    /// user as "check your connection", which was not what had happened. A phone on a mobile network
    /// shares an address with many other subscribers, so it meets that throttle far more often than a
    /// desktop does.
    ///
    /// `MusallaServiceError.invalidResponse` already existed for exactly this and was never thrown
    /// from anywhere. Split out as a static so the rule can be tested against constructed responses
    /// without a network or a stubbed `URLSession`.
    static func validateStatus(of response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw MusallaServiceError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw MusallaServiceError.invalidResponse
        }
    }

    /// Split out from the request so the decoding can be tested against fixtures without a network
    /// call — which matters more now that three element shapes have to be handled rather than one.
    ///
    /// Note on ordering: Overpass returns whatever order it likes and `out center 60` caps the set
    /// arbitrarily rather than by distance. Nearest-first ordering happens afterwards, in
    /// `MusallaPrayerSpaceProvider`. In a dense city the cap could therefore drop somewhere closer
    /// than something it keeps — not a problem at Dubai's density today, and deliberately left for
    /// when there is evidence about which cities it actually bites in.
    static func decodePlaces(from data: Data) throws -> [MusallaPlace] {
        let decoded = try JSONDecoder().decode(OverpassResponse.self, from: data)

        return decoded.elements.compactMap { element in
            // One coordinate path: a node carries its own position; a way or relation carries the
            // centre `out center` asked Overpass to compute. Anything with neither is malformed and
            // is dropped rather than guessed at — we do no geometry of our own.
            guard let coordinates = element.resolvedCoordinates,
                  let elementType = MusallaPlace.ElementType(rawValue: element.type)
            else { return nil }

            let isMusalla = element.tags?["place_of_worship"] == "musalla"
            let taggedName: String? = element.tags?["name"] ?? element.tags?["name:en"]
            let fallbackName: String = isMusalla ? String(localized: "Musalla") : String(localized: "Mosque")

            return MusallaPlace(
                elementType: elementType,
                osmID: element.id,
                name: taggedName ?? fallbackName,
                coordinates: coordinates,
                isDedicatedMusalla: isMusalla
            )
        }
    }
}

private struct OverpassResponse: Decodable {
    let elements: [OverpassElement]
}

private struct OverpassElement: Decodable {
    /// Present on every element: "node", "way" or "relation".
    let type: String
    let id: Int64
    /// Nodes only.
    let lat: Double?
    let lon: Double?
    /// Ways and relations, when `out center` was requested. Nested rather than top-level, which is
    /// why widening the query alone would have changed nothing: every way would have decoded
    /// perfectly and then been discarded for having no `lat`.
    let center: Center?
    let tags: [String: String]?

    struct Center: Decodable {
        let lat: Double
        let lon: Double
    }

    var resolvedCoordinates: Coordinates? {
        if let lat, let lon { return Coordinates(latitude: lat, longitude: lon) }
        if let center { return Coordinates(latitude: center.lat, longitude: center.lon) }
        return nil
    }
}
