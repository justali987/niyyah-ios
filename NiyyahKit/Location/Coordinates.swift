import Foundation
import CoreLocation

/// A plain, `Sendable`, `Codable` latitude/longitude pair. The engine and Qibla math work on this
/// value type rather than `CLLocation` so they stay pure, testable, and usable inside the widget
/// process (which reads the last-known coordinate from the shared App Group store).
public struct Coordinates: Equatable, Codable, Sendable, Hashable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    public init(_ clLocation: CLLocationCoordinate2D) {
        self.latitude = clLocation.latitude
        self.longitude = clLocation.longitude
    }

    public var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// The Kaaba (Masjid al-Haram), Makkah — the fixed target for every Qibla bearing and the
    /// distance-to-Makkah readout. Coordinates are the widely-cited 21.4225°N, 39.8262°E.
    public static let makkah = Coordinates(latitude: 21.4225, longitude: 39.8262)

    /// A pleasant default used for previews and first-launch demo data before location is granted:
    /// Dubai, UAE — the app's primary launch market.
    public static let dubai = Coordinates(latitude: 25.2048, longitude: 55.2708)
}
