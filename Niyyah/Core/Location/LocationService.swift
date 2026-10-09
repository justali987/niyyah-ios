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

    private static let nearbySearchScopeKey = "locationScopedToNearbySearch"

    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var lastCoordinate: Coordinates?
    private(set) var isResolving = false
    /// Set once when the user has explicitly declined, so onboarding can offer the manual path.
    private(set) var hasBeenDenied = false

    /// Invoked with a fully-resolved snapshot (coordinate + place + time zone). The app wires this to
    /// `SettingsStore.setHome`.
    var onResolvedSnapshot: (@MainActor (LocationSnapshot) -> Void)?

    /// True once the user has dealt with location permission *for nearby search*, and not since
    /// asked, in the ordinary flow, for Rahmah to use their location for prayer times.
    ///
    /// This is intent, not authorisation state, and it deliberately outlives both. Someone who
    /// denies the nearby prompt and later turns location on from Settings, as the screen tells them
    /// to, has still only ever been asked about nearby search; the system's answer arrives through
    /// the same callback as any other, and treating it as an ordinary grant would take a fix and
    /// adopt it as Home. Likewise a revocation followed by a re-grant. Only an explicit ordinary
    /// action ends it.
    ///
    /// Persisted, so the next launch cannot mistake an authorised app for one set up for prayer
    /// times. While true, no fix is taken for Home: not on launch, foreground or pull to refresh,
    /// and not when authorisation changes.
    private(set) var isScopedToNearbySearch = false

    /// Shows the system permission prompt. A property only so a test can observe the request
    /// without a dialog appearing in the test host.
    @ObservationIgnored var showPermissionPrompt: () -> Void = {}

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        super.init()
        isScopedToNearbySearch = defaults.bool(forKey: Self.nearbySearchScopeKey)
        manager.delegate = self
        showPermissionPrompt = { [manager] in manager.requestWhenInUseAuthorization() }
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
        endNearbySearchScope()
        showPermissionPrompt()
    }

    /// Prompt for When-In-Use on behalf of nearby search, and nothing else.
    ///
    /// The system answers every permission prompt through the one authorization callback, and that
    /// callback has always taken a fix, resolved it to a place and adopted it as Home — recomputing
    /// prayer times, replacing a manually chosen city, ending travel, rescheduling notifications and
    /// refreshing the Live Activity. Prayer Assistant asking "may I look around you?" must not do any
    /// of that, so asking marks location as scoped to nearby search, and the callback honours it.
    func requestPermissionForNearbySearch() {
        scopeToNearbySearch()
        guard authorizationStatus == .notDetermined else { return }
        showPermissionPrompt()
    }

    /// Records that a nearby search was attempted without permission, so that whatever the user
    /// then does about it — usually enabling location in Settings, as the screen says — is read as
    /// an answer about nearby search. Does nothing once authorised: a person who set location up for
    /// prayer times and then searches nearby has not changed what they set up.
    func scopeForNearbySearchAttempt() {
        if !isAuthorized { scopeToNearbySearch() }
    }

    func scopeToNearbySearch() {
        setNearbySearchScope(true)
    }

    /// Ends nearby-search scope. Called by the explicit ordinary actions — "Use my current location"
    /// and the ordinary permission prompt — which are the user saying that prayer times should
    /// follow where they are.
    func endNearbySearchScope() {
        setNearbySearchScope(false)
    }

    /// Take a single fresh fix if we're allowed to, and adopt it as Home.
    ///
    /// Reached from explicit user actions ("Use my current location"), so it also ends nearby-search
    /// scope.
    func requestLocation() {
        guard isAuthorized else { return }
        endNearbySearchScope()
        takeFix()
    }

    /// The automatic fixes: launch, foreground, pull to refresh. Off while location is scoped to
    /// nearby search.
    func startIfAuthorized() {
        if automaticFixesPermitted { takeFix() }
    }

    var automaticFixesPermitted: Bool { isAuthorized && !isScopedToNearbySearch }

    private func takeFix() {
        guard isAuthorized else { return }
        isResolving = true
        manager.requestLocation()
    }

    private func setNearbySearchScope(_ scoped: Bool) {
        guard isScopedToNearbySearch != scoped else { return }
        isScopedToNearbySearch = scoped
        defaults.set(scoped, forKey: Self.nearbySearchScopeKey)
    }

    /// Records a change of authorisation and says whether the ordinary flow should now take a fix.
    ///
    /// Pure bookkeeping, separate from the delegate method so it can be tested directly. The answer
    /// depends only on whether location is authorised and whether it is scoped to nearby search, so
    /// denial, revocation and re-enabling in Settings cannot change which flow an answer belongs to.
    func applyAuthorizationChange(_ status: CLAuthorizationStatus) -> Bool {
        authorizationStatus = status
        if isDenied { hasBeenDenied = true }
        return automaticFixesPermitted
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

    /// `currentCoordinate()` with the fix's accuracy. What the movement checks compare.
    func currentFix() async throws -> DeviceFix {
        try await TransientCoordinateRequest().fix()
    }

    /// The fix a nearby search starts from. Identical to `currentFix()`, except that trying without
    /// permission also records that location is being asked about for nearby search.
    func nearbySearchFix() async throws -> DeviceFix {
        scopeForNearbySearchAttempt()
        return try await currentFix()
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
