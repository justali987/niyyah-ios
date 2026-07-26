import Foundation

enum MusallaServiceError: Error {
    case invalidResponse
}

/// One mapped mosque or dedicated musalla (prayer room) near a point.
struct MusallaPlace: Identifiable, Sendable {
    let id: Int64
    let name: String
    let coordinates: Coordinates
    /// True for a dedicated `place_of_worship=musalla` tag (the mall/office/airport prayer rooms the
    /// BD notes specifically flagged as under-mapped); false for a full mosque.
    let isDedicatedMusalla: Bool
    var distanceMeters: Double = 0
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
        let query = """
        [out:json][timeout:25];
        (
          node["amenity"="place_of_worship"]["religion"="muslim"](around:\(radiusMeters),\(lat),\(lon));
          node["place_of_worship"="musalla"](around:\(radiusMeters),\(lat),\(lon));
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

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(OverpassResponse.self, from: data)

        return decoded.elements.compactMap { element in
            guard let lat = element.lat, let lon = element.lon else { return nil }
            let isMusalla = element.tags?["place_of_worship"] == "musalla"
            let taggedName: String? = element.tags?["name"] ?? element.tags?["name:en"]
            let fallbackName: String = isMusalla ? String(localized: "Musalla") : String(localized: "Mosque")
            let name: String = taggedName ?? fallbackName
            return MusallaPlace(
                id: element.id,
                name: name,
                coordinates: Coordinates(latitude: lat, longitude: lon),
                isDedicatedMusalla: isMusalla
            )
        }
    }
}

private struct OverpassResponse: Decodable {
    let elements: [OverpassElement]
}

private struct OverpassElement: Decodable {
    let id: Int64
    let lat: Double?
    let lon: Double?
    let tags: [String: String]?
}
