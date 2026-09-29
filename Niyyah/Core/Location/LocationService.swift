import Foundation
import CoreLocation

/// Wraps `CLLocationManager` for the app's modest needs: ask permission at the right moment, take a
/// one-shot fix (prayer times don't need continuous tracking — kinder to the battery and to privacy),
/// and reverse-geocode it into a `LocationSnapshot` (place name + time zone).
///
/// Swift 6 concurrency: the class is `@MainActor`, but `CLLocationManagerDelegate` methods are not
/// isolated, so they're marked `nonisolated` and only read `Sendable` values off the delegate
/// parameters before hopping back to the main actor. `CLLocation`/`CLPlacemark` never cross an actor
/// boundary.
@MainActor
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var lastCoordinate: Coordinates?
    private(set) var isResolving = false
    /// Set once when the user has explicitly declined, so onboarding can offer the manual path.
    private(set) var hasBeenDenied = false

    /// Invoked with a fully-resolved snapshot (coordinate + place + time zone). The app wires this to
    /// `SettingsStore.setHome`.
    var onResolvedSnapshot: (@MainActor (LocationSnapshot) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        // Kilometre accuracy is plenty for prayer times and the Qibla bearing, and is battery- and
        // privacy-friendly.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorizationStatus = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    /// Prompt for When-In-Use. Called from onboarding / the location sheet, never at cold launch.
    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Take a single fresh fix if we're allowed to.
    func requestLocation() {
        guard isAuthorized else { return }
        isResolving = true
        manager.requestLocation()
    }

    func startIfAuthorized() {
        if isAuthorized { requestLocation() }
    }

    // MARK: - Transient device coordinate

    /// Where the phone physically is, right now, for callers that must not disturb where Rahmah
    /// prays.
    ///
    /// Deliberately separate from everything above. `requestLocation()` exists to answer "where does
    /// this user live" and its answer is adopted as home, recomputing prayer times, rescheduling
    /// notifications and refreshing the Live Activity. That is correct for its purpose and wrong for
    /// this one: someone with a city chosen by hand, or a travel override in force, must be able to
    /// ask what is near them without their prayer times silently moving to wherever they are
    /// standing.
    ///
    /// The work happens in `TransientCoordinateRequest`, which owns its own manager and delegate and
    /// holds no reference to this class, to settings, or to a geocoder. The isolation is structural
    /// rather than careful: there is no path from that object to `onResolvedSnapshot` or `setHome`,
    /// so no future edit here can accidentally open one.
    ///
    /// Never prompts. An unauthorised call throws `DeviceLocationError.permissionNotGranted` and the
    /// caller decides whether to explain and ask, because only the caller knows what it is for.
    /// Nothing is persisted, reverse-geocoded, or written to settings.
    func currentCoordinate() async throws -> Coordinates {
        try await TransientCoordinateRequest().coordinate()
    }

    // MARK: - CLLocationManagerDelegate (nonisolated)

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if self.isDenied { self.hasBeenDenied = true }
            if self.isAuthorized { self.requestLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let coordinate = location.coordinate // Sendable C struct
        Task { @MainActor in
            self.lastCoordinate = Coordinates(coordinate)
            self.resolveSnapshot(for: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.isResolving = false }
    }

    // MARK: - Reverse geocoding

    private func resolveSnapshot(for location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            // Extract only Sendable primitives here (this closure is not main-actor isolated).
            let placemark = placemarks?.first
            let name = placemark?.locality ?? placemark?.name ?? "Current location"
            let timeZoneID = (placemark?.timeZone ?? .current).identifier
            let coordinate = Coordinates(location.coordinate)
            Task { @MainActor in
                guard let self else { return }
                self.isResolving = false
                self.onResolvedSnapshot?(
                    LocationSnapshot(
                        coordinates: coordinate,
                        placeName: name,
                        timeZoneIdentifier: timeZoneID,
                        isManual: false
                    )
                )
            }
        }
    }
}
