import Foundation
import CoreLocation
import SwiftUI

/// The state of one nearby-prayer-space search, and the rules about when a search may happen.
///
/// Separate from the view so the sequence can be tested without GPS or Overpass: both the coordinate
/// source and the prayer-space service are handed in at call time, so a test supplies a fixed
/// coordinate and a stub provider and asserts on the resulting state.
///
/// The rule this type exists to enforce is the one the whole milestone was built around: the search
/// origin is the **phone's** coordinate, and if that cannot be had, the search does not run. There is
/// deliberately no parameter, field or code path here that could supply the configured prayer-time
/// location instead. Someone with a city chosen by hand, standing somewhere else, must never be shown
/// that city's mosques under the heading "nearby".
@MainActor
@Observable
final class NearbyPrayerSpacesModel {

    enum Failure: Equatable {
        /// Not authorised. The screen explains and offers to ask; it does not search.
        case permissionNotGranted
        /// Authorised, but no usable fix — indoors, or Core Location declined to answer.
        case locationUnavailable
        case locationTimedOut
        /// The provider answered, and refused. A non-2xx status — throttled, overloaded, or briefly
        /// down. Distinct from the two below because it is the only one the user can do nothing about
        /// except wait, and because saying "check your connection" when the connection was fine
        /// enough to receive a refusal is simply untrue.
        case providerRefused

        /// The provider answered with something that was not prayer spaces. Decoding failed on a
        /// response the server considered successful.
        case providerUnexpectedData

        /// Anything else: no network, or a failure of a kind not recognised here.
        ///
        /// Deliberately the catch-all rather than folding unknown errors into one of the named cases
        /// above. Naming a cause we have not established is the exact mistake that hid this bug for a
        /// build — an HTTP refusal reported as a connection problem — and an unrecognised error
        /// deserves the vaguest wording, not the most confident.
        case providerFailed
    }

    enum State: Equatable {
        case idle
        case searching
        /// A successful search that found places.
        case results([PrayerSpace])
        /// A successful search that found nothing mapped. Not an error: the search worked, and the
        /// absence is in the map data rather than in the world.
        case foundNothingMapped
        case failed(Failure)
    }

    /// What the model last found, as found. Views read `displayState`, which also accounts for how
    /// long ago that was; this stays the plain record so tests and the search itself have something
    /// unambiguous to compare against.
    private(set) var state: State = .idle

    /// Where and when the current results were searched from. Set only while `state` holds a
    /// successful search, and cleared with it.
    private(set) var provenance: SearchProvenance?

    /// Why the last set of results was dropped, until something replaces it. Lets the screen say
    /// "these are out of date" instead of silently going back to the start.
    private(set) var lastExpiry: ResultExpiry?

    private let clock: () -> Date

    /// Incremented by every `reset()`, so a search can tell that it has been overtaken.
    @ObservationIgnored private var epoch = 0

    /// Whether the feature is switched on. Asked at every point that could touch the device's
    /// location or hold results, so turning "Nearby prayer spaces" off ends all of it: no search, no
    /// position reads, and nothing from an earlier search left to show. Defaults to on so the model
    /// stays usable on its own; the app supplies the real setting.
    @ObservationIgnored var isFeatureEnabled: () -> Bool = { true }

    init(clock: @escaping () -> Date = { Date() }) {
        self.clock = clock
    }

    /// Walking routes for whichever of the results could be routed, keyed by `PrayerSpace.id`.
    ///
    /// Separate from `state` rather than folded into `.results`, for two reasons. The results are
    /// complete and worth showing the moment they arrive, while routes come later and may never
    /// arrive at all — putting them in the same value would make the list wait for the slower half.
    /// And a missing key is exactly the right representation of "no route available": the space is
    /// still in `state`, still shown, just without a walking time.
    private(set) var routes: [PrayerSpace.ID: PrayerSpaceRoute] = [:]

    var isSearching: Bool { state == .searching }

    /// The route for one space, if it was shortlisted and Apple could answer.
    func route(for space: PrayerSpace) -> PrayerSpaceRoute? {
        routes[space.id]
    }

    /// The spaces currently on screen, or none.
    ///
    /// Reads `state` rather than keeping a second copy, so there is nothing that could fall out of
    /// step with what the list is showing.
    var results: [PrayerSpace] {
        if case .results(let spaces) = displayState { return spaces }
        return []
    }

    /// Whether the held results have outlived `NearbySearchFreshness.maximumAge`. Judged against this
    /// model's own clock, not the prayer-timeline instant passed to `opportunity`, because the two
    /// answer different questions: how long ago the search happened, and where the prayer day is.
    private var timeExpiry: ResultExpiry? {
        switch state {
        case .results, .foundNothingMapped:
            guard let provenance else { return .elapsedTime }
            return NearbySearchFreshness.expiry(for: provenance, now: clock())
        case .idle, .searching, .failed:
            return nil
        }
    }

    /// What a screen should show. Identical to `state` until the results are too old to trust, then
    /// `.idle`, so places and walking times stop being presented as current without anything having
    /// to mutate state during a render.
    ///
    /// Re-evaluated whenever the surrounding `TimelineView` ticks (once a minute), so expiry shows
    /// up within a minute of the limit rather than at the next unrelated redraw.
    var displayState: State {
        guard isFeatureEnabled() else { return .idle }
        return timeExpiry == nil ? state : .idle
    }

    /// Why the screen is showing the start state in place of earlier results, if it is.
    var expiryNotice: ResultExpiry? {
        timeExpiry ?? lastExpiry
    }

    /// What the opportunity engine makes of the current results, given a prayer context.
    ///
    /// The integration point, and deliberately the whole of it: a pure read of state this model
    /// already holds, handed to a pure engine. Nothing is stored, nothing is scheduled, no second
    /// pipeline exists, and calling it twice with the same arguments gives the same answer — which is
    /// why the view can call it during render without anything drifting.
    ///
    /// Both sources of truth stay where they are. The prayer timing arrives as a
    /// `PrayerAssistantSummary` built from the one prayer engine, and the engine reads
    /// `timeUntilNext` off it rather than recomputing anything. The ranking is whatever
    /// `PrayerSpaceRouting.displayOrder` already decided, which is the order this screen lists.
    ///
    /// Expired results produce no guidance at all: `results` is empty once they are too old, so the
    /// engine answers `.noNearbySpaces` rather than advising from a position the person has left.
    func opportunity(for prayer: PrayerAssistantSummary?, now: Date) -> PrayerOpportunity {
        PrayerOpportunityEngine.assess(
            PrayerOpportunityInput(
                now: now,
                prayer: prayer,
                candidates: results,
                routes: routes
            )
        )
    }

    /// Runs one search. Repeated taps while one is in flight are ignored rather than queued or
    /// cancelled — a second Overpass call answering out of order would be worse than a brief wait.
    ///
    /// - Parameters:
    ///   - coordinate: the phone's current position. The only permitted origin.
    ///   - service: where prayer spaces come from.
    ///   - routing: where walking routes come from, or nil to skip routing entirely. Optional so the
    ///     search is testable, and usable, without any routing at all — results never depend on it.
    func search(
        coordinate: () async throws -> Coordinates,
        service: any PrayerSpaceService,
        radiusMeters: Int = MusallaPrayerSpaceProvider.defaultRadiusMeters,
        routing: (any PrayerSpaceRoutingService)? = nil
    ) async {
        // No accuracy was supplied, so it is assumed to be the worst an accepted fix can be. That
        // only ever delays a movement expiry; it cannot cause one.
        await performSearch(
            acquire: {
                DeviceFix(
                    coordinates: try await coordinate(),
                    horizontalAccuracy: TransientCoordinateRequest.maximumHorizontalAccuracy
                )
            },
            service: service,
            radiusMeters: radiusMeters,
            routing: routing
        )
    }

    /// `search(coordinate:service:radiusMeters:routing:)` for a source that knows how accurate its
    /// fix is. The accuracy is kept with the origin so later movement can be told from error.
    func search(
        fix: () async throws -> DeviceFix,
        service: any PrayerSpaceService,
        radiusMeters: Int = MusallaPrayerSpaceProvider.defaultRadiusMeters,
        routing: (any PrayerSpaceRoutingService)? = nil
    ) async {
        await performSearch(acquire: fix, service: service, radiusMeters: radiusMeters, routing: routing)
    }

    private func performSearch(
        acquire: () async throws -> DeviceFix,
        service: any PrayerSpaceService,
        radiusMeters: Int,
        routing: (any PrayerSpaceRoutingService)?
    ) async {
        guard isFeatureEnabled() else {
            reset()
            return
        }
        guard state != .searching else { return }
        state = .searching
        let searchEpoch = epoch
        // Any routes still on screen belong to the previous search, from a position the person may
        // have since left.
        routes = [:]
        provenance = nil
        lastExpiry = nil

        // True while this search still belongs on screen. A `reset()` in the meantime, including the
        // one made when the feature is switched off, ends it for good: a search that was in flight
        // across an off-and-on must not deliver its results afterwards.
        func isCurrent() -> Bool { searchEpoch == epoch && isFeatureEnabled() }

        let deviceFix: DeviceFix
        do {
            deviceFix = try await acquire()
        } catch let error as DeviceLocationError {
            guard searchEpoch == epoch else { return }
            // Each of these gets different wording, because "you never allowed this" and "we couldn't
            // find you just now" ask the user for entirely different things.
            switch error {
            case .permissionNotGranted: state = .failed(.permissionNotGranted)
            case .timedOut: state = .failed(.locationTimedOut)
            case .unavailable, .cancelled: state = .failed(.locationUnavailable)
            }
            return
        } catch {
            guard searchEpoch == epoch else { return }
            state = .failed(.locationUnavailable)
            return
        }

        guard isCurrent() else { return abandon(searchEpoch) }

        let origin = deviceFix.coordinates
        let obtainedAt = clock()

        let spaces: [PrayerSpace]
        do {
            spaces = try await service.nearby(coordinates: origin, radiusMeters: radiusMeters)
        } catch {
            guard searchEpoch == epoch else { return }
            state = .failed(Failure.classifying(error))
            return
        }
        guard isCurrent() else { return abandon(searchEpoch) }

        provenance = SearchProvenance(
            origin: origin,
            originAccuracy: deviceFix.horizontalAccuracy,
            obtainedAt: obtainedAt
        )
        state = spaces.isEmpty ? .foundNothingMapped : .results(spaces)

        // Routing happens after the results are already on screen, and cannot change them. If it is
        // slow, the list is still there; if it fails for everything, the list is unchanged and each
        // row shows its straight-line distance alone.
        guard let routing, !spaces.isEmpty else { return }
        let found = await routing.walkingRoutes(
            for: PrayerSpaceRouting.shortlist(spaces),
            from: origin
        )
        guard isCurrent() else { return abandon(searchEpoch) }
        routes = found
    }

    /// Leaves a search that is no longer wanted. If something else has since reset the model it
    /// already holds the right state and is left alone; only a feature that is off right now, with
    /// nothing having reset it yet, still has this search's partial state to clear.
    private func abandon(_ searchEpoch: Int) {
        if searchEpoch == epoch { reset() }
    }

    /// The setting for this feature changed. Switching it off clears everything held, now, rather
    /// than whenever a screen or task next looks: the toggle is on another tab, so nothing that
    /// reads this model need be running when it is flipped, and what was held must not be waiting
    /// when it is flipped back on.
    func featureEnabledChanged(to isEnabled: Bool) {
        if !isEnabled { reset() }
    }

    /// Checks whether the person has moved far enough from where the results were found, or enough
    /// time has passed, for them to stop being trustworthy, and drops them if so.
    ///
    /// `position` is handed in, like the search's coordinate, and is expected to be the isolated
    /// device-location path. It is asked for only while there are results to protect, and a failure
    /// to obtain one is ignored: not knowing where the phone is, is not evidence that it moved. The
    /// time limit still bounds that case.
    ///
    /// With the feature switched off the held results are dropped and the position is not read.
    func revalidate(position: () async throws -> DeviceFix) async {
        guard isFeatureEnabled() else {
            if holdsResults || provenance != nil { reset() }
            return
        }
        guard let held = provenance, holdsResults else { return }

        if let expiry = NearbySearchFreshness.expiry(for: held, now: clock()) {
            expire(because: expiry)
            return
        }

        guard let current = try? await position() else { return }
        // A new search may have started, or finished, while waiting for the fix. The comparison only
        // applies to the results it was meant for.
        guard provenance == held else { return }

        if let expiry = NearbySearchFreshness.expiry(for: held, now: clock(), currentFix: current) {
            expire(because: expiry)
        }
    }

    private var holdsResults: Bool {
        switch state {
        case .results, .foundNothingMapped: true
        case .idle, .searching, .failed: false
        }
    }

    /// Keeps checking, for as long as results are held, that the person has not moved away from
    /// them. Run from a view's `.task`, so it lasts only while a screen showing results is on
    /// screen and stops with it; returns as soon as there is nothing left to protect, including
    /// when it expires the results itself.
    ///
    /// Checks immediately, then every `interval`. Without this, results shown on Today would stay
    /// up while someone drove away, until the five-minute limit — the app only looked again when it
    /// returned to the foreground.
    func monitorMovement(
        every interval: Duration = NearbySearchFreshness.monitoringInterval,
        position: () async throws -> DeviceFix
    ) async {
        while !Task.isCancelled, holdsResults {
            await revalidate(position: position)
            guard !Task.isCancelled, holdsResults else { return }
            try? await Task.sleep(for: interval)
        }
    }

    private func expire(because expiry: ResultExpiry) {
        state = .idle
        routes = [:]
        provenance = nil
        lastExpiry = expiry
    }

    /// Returns to the pre-search state so the button can be offered again after a failure.
    func reset() {
        epoch += 1
        state = .idle
        routes = [:]
        provenance = nil
        lastExpiry = nil
    }
}

extension NearbyPrayerSpacesModel.Failure {

    /// Sorts a provider error into the three outcomes worth telling apart.
    ///
    /// Uses the error chain that already exists rather than introducing an error architecture:
    /// `MusallaServiceError` is thrown by the service's own status check, and `DecodingError` and
    /// `URLError` are Foundation's. Nothing new had to be invented to distinguish them.
    ///
    /// A genuine network failure (`URLError`) and an error of a kind not recognised here both land on
    /// `.providerFailed` and its existing connectivity wording. That is deliberate rather than an
    /// oversight: a transport failure *is* a connectivity problem, and an unrecognised failure
    /// deserves the vaguest wording available rather than a confident guess. Only the two causes the
    /// service can actually establish get their own message.
    ///
    /// Written as a `static` on the nested enum, which carries no actor isolation, so a synchronous
    /// test can call it directly — a static on the `@MainActor` class itself would not be readable
    /// from an `XCTAssert` autoclosure.
    static func classifying(_ error: any Error) -> Self {
        if error is MusallaServiceError { return .providerRefused }
        if error is DecodingError { return .providerUnexpectedData }
        return .providerFailed
    }
}

/// What a failed search should offer to do next.
enum NearbyFailureAction: Equatable {
    /// Ask iOS for location permission, for nearby search only.
    case requestPermission
    /// Permission was refused, so asking again does nothing; the explanation and the way to Settings
    /// are on Prayer Assistant.
    case openPrayerAssistant
    /// Run the search again.
    case searchAgain
}

extension NearbyPrayerSpacesModel.Failure {

    /// "Try again" is only useful when trying again could come out differently. After a permission
    /// failure it cannot, until permission changes — so the action follows the authorisation state
    /// instead of repeating the failure. Pure, so Today's wiring can be tested.
    func action(authorization: CLAuthorizationStatus) -> NearbyFailureAction {
        guard self == .permissionNotGranted else { return .searchAgain }
        switch authorization {
        case .notDetermined: return .requestPermission
        case .denied, .restricted: return .openPrayerAssistant
        case .authorizedWhenInUse, .authorizedAlways: return .searchAgain
        @unknown default: return .openPrayerAssistant
        }
    }
}

extension NearbyPrayerSpacesModel.Failure {

    /// What to tell someone, for each way a search can fail.
    ///
    /// Lifted out of `PrayerIntelligenceView`, where it was a private method, because Today's summary
    /// card needs the same words and copying them would have created a second taxonomy that could
    /// drift — the two screens describing one failure differently is worse than either wording on its
    /// own. One enum, one mapping, two callers.
    ///
    /// Each case says what actually happened and, where the person can do something, what. None of
    /// them blames the connection for a problem that was not the connection: that conflation is the
    /// bug `2c4afde` existed to fix, and keeping these distinct is what preserves it.
    var message: LocalizedStringKey {
        switch self {
        case .permissionNotGranted:
            "Rahmah needs your current location to find places to pray near you."
        case .locationTimedOut:
            "Finding your location took too long. Try again, or move somewhere with a clearer signal."
        case .locationUnavailable:
            "Rahmah couldn't work out where you are just now."
        case .providerRefused:
            "The prayer-space service is busy right now. Try again in a moment."
        case .providerUnexpectedData:
            "Couldn't read the prayer-space data just now. Try again in a moment."
        case .providerFailed:
            "Couldn't load nearby prayer spaces. Check your connection and try again."
        }
    }
}
