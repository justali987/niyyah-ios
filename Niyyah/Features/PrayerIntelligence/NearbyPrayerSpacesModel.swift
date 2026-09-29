import Foundation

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
        /// The prayer-space provider itself failed: no network, Overpass down, a bad response.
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

    var isSearching: Bool { state == .searching }

    /// Runs one search. Repeated taps while one is in flight are ignored rather than queued or
    /// cancelled — a second Overpass call answering out of order would be worse than a brief wait.
    ///
    /// - Parameters:
    ///   - coordinate: the phone's current position. The only permitted origin.
    ///   - service: where prayer spaces come from.
    func search(
        coordinate: () async throws -> Coordinates,
        service: any PrayerSpaceService,
        radiusMeters: Int = MusallaPrayerSpaceProvider.defaultRadiusMeters
    ) async {
        guard state != .searching else { return }
        state = .searching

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

        do {
            let spaces = try await service.nearby(coordinates: origin, radiusMeters: radiusMeters)
            state = spaces.isEmpty ? .foundNothingMapped : .results(spaces)
        } catch {
            state = .failed(.providerFailed)
        }
    }

    /// Returns to the pre-search state so the button can be offered again after a failure.
    func reset() {
        state = .idle
    }
}
