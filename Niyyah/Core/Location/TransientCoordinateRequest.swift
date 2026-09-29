import Foundation
import CoreLocation

/// Why a transient coordinate request failed. Deliberately distinguishable, because Prayer Assistant
/// must say different things for "you never granted this" and "the GPS didn't answer in time" — and
/// must never quietly search around the prayer-time city when it has no idea where the phone is.
enum DeviceLocationError: Error, Equatable {
    /// Not authorised. This request never prompts; the caller owns that conversation.
    case permissionNotGranted
    /// No usable fix within the timeout.
    case timedOut
    /// Core Location failed, or returned nothing valid.
    case unavailable
    case cancelled
}

/// One shot at "where is the phone right now", and nothing else.
///
/// This object exists so that the side effects of the ordinary location flow are **structurally
/// unreachable** from a transient request, rather than merely avoided by careful sequencing. It holds
/// its own `CLLocationManager`, is its own delegate, and has no reference to `LocationService`,
/// `SettingsStore`, `AppModel`, or a geocoder. There is no path from here to `onResolvedSnapshot`,
/// `setHome`, a prayer-time refresh, a notification reschedule or a Live Activity update, because
/// there is nothing here to reach them through.
///
/// That isolation is the whole reason for a second manager. Sharing the existing one would route
/// both flows through a single `didUpdateLocations`, where a fix requested by `onForeground()` and a
/// fix requested by Prayer Assistant are indistinguishable — so either the transient request would
/// swallow a refresh the app needed, or it would trigger the `setHome` cascade it exists to avoid.
///
/// Lives only for the duration of one request. Manager, delegate and continuation are released on
/// success, failure, timeout and cancellation alike.
@MainActor
final class TransientCoordinateRequest: NSObject, CLLocationManagerDelegate {

    /// A one-shot fix is allowed this long before giving up. Ten seconds is long enough for a warm
    /// GPS or a Wi-Fi fix indoors — which is where prayer rooms are — and short enough that nobody
    /// is left watching a spinner wondering whether the app has hung. No retries: a second attempt
    /// belongs to the caller, who knows whether the user is still waiting.
    static let timeout: Duration = .seconds(10)

    /// Rejects a cached fix older than this. Core Location will happily hand back a position from an
    /// hour ago, which for "what is near me" could be a different city.
    private static let maximumFixAge: TimeInterval = 60

    private var manager: CLLocationManager?
    private var continuation: CheckedContinuation<Coordinates, Error>?
    private var timeoutTask: Task<Void, Never>?

    /// The single completion path. Every outcome goes through here, and the `continuation` being
    /// nilled first is what makes a second call a no-op — so a late delegate callback arriving after
    /// a timeout, or a success followed by an error, cannot resume twice.
    private func finish(_ result: Result<Coordinates, Error>) {
        guard let pending = continuation else { return }
        continuation = nil

        timeoutTask?.cancel()
        timeoutTask = nil

        manager?.stopUpdatingLocation()
        manager?.delegate = nil
        manager = nil

        pending.resume(with: result)
    }

    /// Requests one fix. Never prompts: an unauthorised call fails immediately, because the decision
    /// about whether to ask belongs to the screen that can explain why it is asking.
    func coordinate() async throws -> Coordinates {
        let probe = CLLocationManager()
        let status = probe.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            throw DeviceLocationError.permissionNotGranted
        }

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Coordinates, Error>) in
                continuation = c

                let manager = CLLocationManager()
                manager.delegate = self
                // Tighter than the app's kilometre default: prayer rooms sit inside malls, airports
                // and hospitals, where a hundred metres is enough to reorder what is "nearest".
                manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
                self.manager = manager

                timeoutTask = Task { [weak self] in
                    try? await Task.sleep(for: Self.timeout)
                    guard !Task.isCancelled else { return }
                    self?.finish(.failure(DeviceLocationError.timedOut))
                }

                manager.requestLocation()
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.finish(.failure(DeviceLocationError.cancelled))
            }
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Only `Sendable` primitives cross the actor boundary, as everywhere else in this codebase.
        let candidates: [(coordinate: CLLocationCoordinate2D, accuracy: Double, age: TimeInterval)] =
            locations.map { ($0.coordinate, $0.horizontalAccuracy, -$0.timestamp.timeIntervalSinceNow) }

        Task { @MainActor [weak self] in
            guard let self else { return }

            // A negative horizontal accuracy means the coordinate is invalid, not merely vague. Stale
            // fixes are dropped too. Of what survives, the most accurate wins — deliberately not a
            // scoring system, just the two checks that prevent an obviously wrong answer.
            let usable = candidates
                .filter { $0.accuracy >= 0 && CLLocationCoordinate2DIsValid($0.coordinate) }
                .filter { $0.age <= Self.maximumFixAge }
                .min { $0.accuracy < $1.accuracy }

            if let usable {
                self.finish(.success(Coordinates(usable.coordinate)))
            } else {
                self.finish(.failure(DeviceLocationError.unavailable))
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            self?.finish(.failure(DeviceLocationError.unavailable))
        }
    }
}
