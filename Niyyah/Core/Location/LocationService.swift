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
    private let defaults: UserDefaults

    private static let nearbySearchOnlyGrantKey = "locationGrantedForNearbySearchOnly"

    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var lastCoordinate: Coordinates?
    private(set) var isResolving = false
    /// Set once when the user has explicitly declined, so onboarding can offer the manual path.
    private(set) var hasBeenDenied = false

    /// Invoked with a fully-resolved snapshot (coordinate + place + time zone). The app wires this to
    /// `SettingsStore.setHome`.
    var onResolvedSnapshot: (@MainActor (LocationSnapshot) -> Void)?

    /// True while a permission prompt that Prayer Assistant started is waiting for an answer. The
    /// system reports the answer through the same delegate callback as any other, so this is what
    /// tells that callback whose prompt it is.
    private var nearbySearchPermissionPending = false

    /// True once permission was granted through the nearby-search prompt and the user has not since
    /// asked, in the ordinary flow, for Rahmah to use their location for prayer times.
    ///
    /// Persisted, because the grant outlives the process: without it the next launch would see an
    /// authorised app and take a fix for Home exactly as if the user had set location up for prayer
    /// times. While true, the automatic fixes (launch, foreground, pull to refresh) stay off.
    private(set) var isGrantedForNearbySearchOnly = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        super.init()
        isGrantedForNearbySearchOnly = defaults.bool(forKey: Self.nearbySearchOnlyGrantKey)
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
    ///
    /// This is the *ordinary* flow: the answer is followed by a fix that becomes Home. Prayer
    /// Assistant must not use it — see `requestPermissionForNearbySearch()`.
    func requestPermission() {
        nearbySearchPermissionPending = false
        manager.requestWhenInUseAuthorization()
    }

    /// Prompt for When-In-Use on behalf of nearby search, and nothing else.
    ///
    /// The system answers every permission prompt through the one authorization callback, and that
    /// callback has always taken a fix, resolved it to a place and adopted it as Home — recomputing
    /// prayer times, replacing a manually chosen city, ending travel, rescheduling notifications and
    /// refreshing the Live Activity. Prayer Assistant asking "may I look around you?" must not do any
    /// of that, so a prompt started here is marked, and the callback skips the fix for it.
    ///
    /// Nothing happens if the question has already been answered: iOS will not ask twice, and arming
    /// the marker with no prompt coming would leave it set for an unrelated later answer.
    func requestPermissionForNearbySearch() {
        guard armNearbySearchPermissionRequest() else { return }
        manager.requestWhenInUseAuthorization()
    }

    /// The part of `requestPermissionForNearbySearch()` that does not touch the system, so the
    /// decision can be tested without a prompt appearing in the test host.
    @discardableResult
    func armNearbySearchPermissionRequest() -> Bool {
        guard authorizationStatus == .notDetermined else { return false }
        nearbySearchPermissionPending = true
        return true
    }

    /// Take a single fresh fix if we're allowed to, and adopt it as Home.
    ///
    /// Reached from explicit user actions ("Use my current location"), so it also ends a
    /// nearby-search-only grant: the user has now said they want their location used for prayer
    /// times.
    func requestLocation() {
        guard isAuthorized else { return }
        setNearbySearchOnlyGrant(false)
        takeFix()
    }

    /// The automatic fixes: launch, foreground, pull to refresh. Off while location is authorised
    /// only because nearby search asked for it.
    func startIfAuthorized() {
        if automaticFixesPermitted { takeFix() }
    }

    var automaticFixesPermitted: Bool { isAuthorized && !isGrantedForNearbySearchOnly }

    private func takeFix() {
        guard isAuthorized else { return }
        isResolving = true
        manager.requestLocation()
    }

    private func setNearbySearchOnlyGrant(_ granted: Bool) {
        guard isGrantedForNearbySearchOnly != granted else { return }
        isGrantedForNearbySearchOnly = granted
        defaults.set(granted, forKey: Self.nearbySearchOnlyGrantKey)
    }

    /// Records a change of authorisation and says whether the ordinary flow should now take a fix.
    ///
    /// Pure bookkeeping, separate from the delegate method so it can be tested directly. Returns
    /// false for an answer to the nearby-search prompt, which is remembered instead of acted on.
    /// Revoking or resetting permission clears that memory — there is no longer a grant to scope.
    func applyAuthorizationChange(_ status: CLAuthorizationStatus) -> Bool {
        authorizationStatus = status
        if isDenied { hasBeenDenied = true }

        let answeredNearbySearchPrompt = nearbySearchPermissionPending && status != .notDetermined
        if answeredNearbySearchPrompt { nearbySearchPermissionPending = false }

        if !isAuthorized {
            setNearbySearchOnlyGrant(false)
            return false
        }
        if answeredNearbySearchPrompt {
            setNearbySearchOnlyGrant(true)
            return false
        }
        return !isGrantedForNearbySearchOnly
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
            if self.applyAuthorizationChange(status) { self.takeFix() }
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
