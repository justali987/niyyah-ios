import Foundation
import CoreLocation

/// One geocoded city result, already turned into a `LocationSnapshot` (marked manual). The `id` lets
/// SwiftUI lists diff results.
struct CityResult: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let snapshot: LocationSnapshot
}

/// Forward-geocoding for the "search for a city" path used when location is denied or the user is
/// planning travel. Wraps `CLGeocoder`; results are `LocationSnapshot`s carrying the city's own time
/// zone so times are correct for the searched place.
@MainActor
@Observable
final class CitySearchService {
    private let geocoder = CLGeocoder()

    private(set) var results: [CityResult] = []
    private(set) var isSearching = false

    func clear() {
        results = []
    }

    func search(_ query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            results = []
            return
        }
        // Cancel any in-flight geocode so rapid typing doesn't interleave results.
        if geocoder.isGeocoding { geocoder.cancelGeocode() }
        isSearching = true
        defer { isSearching = false }

        // Bridge through the completion API and build the (Sendable) `CityResult`s inside the handler,
        // so no non-Sendable `CLPlacemark` ever crosses back to the main actor (Swift 6-safe).
        results = await withCheckedContinuation { continuation in
            geocoder.geocodeAddressString(trimmed) { placemarks, _ in
                let cities: [CityResult] = (placemarks ?? []).compactMap { placemark in
                    guard let location = placemark.location else { return nil }
                    let city = placemark.locality ?? placemark.name ?? trimmed
                    let region = [placemark.administrativeArea, placemark.country]
                        .compactMap { $0 }
                        .joined(separator: ", ")
                    let timeZoneID = (placemark.timeZone ?? .current).identifier
                    return CityResult(
                        id: "\(location.coordinate.latitude),\(location.coordinate.longitude)",
                        title: city,
                        subtitle: region,
                        snapshot: LocationSnapshot(
                            coordinates: Coordinates(location.coordinate),
                            placeName: city,
                            timeZoneIdentifier: timeZoneID,
                            isManual: true
                        )
                    )
                }
                continuation.resume(returning: cities)
            }
        }
    }
}
