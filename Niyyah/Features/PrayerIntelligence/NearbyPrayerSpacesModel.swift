import Foundation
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

    private(set) var state: State = .idle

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
        if case .results(let spaces) = state { return spaces }
        return []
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
        guard state != .searching else { return }
        state = .searching
        // Any routes still on screen belong to the previous search, from a position the person may
        // have since left.
        routes = [:]

        let origin: Coordinates
        do {
            origin = try await coordinate()
        } catch let error as DeviceLocationError {
            // Each of these gets different wording, because "you never allowed this" and "we couldn't
            // find you just now" ask the user for entirely different things.
            switch error {
            case .permissionNotGranted: state = .failed(.permissionNotGranted)
            case .timedOut: state = .failed(.locationTimedOut)
            case .unavailable, .cancelled: state = .failed(.locationUnavailable)
            }
            return
        } catch {
            state = .failed(.locationUnavailable)
            return
        }

        let spaces: [PrayerSpace]
        do {
            spaces = try await service.nearby(coordinates: origin, radiusMeters: radiusMeters)
            state = spaces.isEmpty ? .foundNothingMapped : .results(spaces)
        } catch {
            state = .failed(Failure.classifying(error))
            return
        }

        // Routing happens after the results are already on screen, and cannot change them. If it is
        // slow, the list is still there; if it fails for everything, the list is unchanged and each
        // row shows its straight-line distance alone.
        guard let routing, !spaces.isEmpty else { return }
        routes = await routing.walkingRoutes(
            for: PrayerSpaceRouting.shortlist(spaces),
            from: origin
        )
    }

    /// Returns to the pre-search state so the button can be offered again after a failure.
    func reset() {
        state = .idle
        routes = [:]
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
