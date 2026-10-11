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

/// A physical device position together with how sure Core Location was of it.
///
/// The accuracy travels with the coordinate because two positions can only be compared honestly
/// when each one's uncertainty is known: a phone that has not moved can report centres hundreds of
/// metres apart if both fixes were indoor Wi-Fi ones.
struct DeviceFix: Equatable, Sendable {
    let coordinates: Coordinates
    /// Horizontal accuracy radius in metres, as Core Location reported it. Always non-negative.
    let horizontalAccuracy: Double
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

    /// A one-shot fix is allowed this long before giving up. Short enough that nobody is left
    /// watching a spinner wondering whether the app has hung. No retries: a second attempt belongs to
    /// the caller, who knows whether the user is still waiting.
    ///
    /// Raised from ten seconds after a device timed out indoors. The timeout was the lesser part of
    /// that failure — see `requestedAccuracy` — but a cold radio start deserves a little more room.
    static let timeout: Duration = .seconds(15)

    /// What this request asks Core Location to aim for.
    ///
    /// A hundred metres, not ten. Ten effectively asks for GPS, and prayer rooms are indoors — inside
    /// malls, airports and hospitals — where GPS is exactly what is missing and Wi-Fi positioning
    /// typically lands between twenty and sixty-five metres. The original setting was chosen for the
    /// places this feature serves and failed hardest in them.
    ///
    /// This is a *requested target*, not a contract: Core Location decides how hard and how long to
    /// work for it, and what it eventually hands back may be better or worse. Nothing here depends on
    /// it being honoured. Whether a fix is good enough for Rahmah is decided by `isUsable`, below.
    ///
    /// `nonisolated`, like the two thresholds below it, because `isUsable` is nonisolated and has to
    /// read them — and so that a test can assert them without hopping to the main actor, which a
    /// plain `XCTAssert` autoclosure cannot do.
    nonisolated static let requestedAccuracy = kCLLocationAccuracyHundredMeters

    /// The loosest fix worth searching from.
    ///
    /// Two hundred and fifty metres against a three-kilometre search radius is an eight per cent
    /// boundary error — enough to admit an ordinary indoor Wi-Fi fix, and tight enough to exclude a
    /// cell-tower-only one, which can be a kilometre or more out and would centre the search in the
    /// wrong district entirely.
    ///
    /// This ceiling is new. The previous code accepted *any* non-negative accuracy and simply picked
    /// the best of what arrived, so asking Core Location for less precision without adding this would
    /// have been a genuine loosening. Together they make the request quicker to answer and stricter
    /// about what it will accept.
    nonisolated static let maximumHorizontalAccuracy: CLLocationAccuracy = 250

    /// Rejects a fix older than this. Core Location will happily hand back a position from an hour
    /// ago, which for "what is near me" could be a different city.
    ///
    /// Thirty seconds, down from two minutes. The original reasoning assumed somebody looking for
    /// somewhere to pray is standing still or walking, and explicitly noted that at road speed two
    /// minutes would be nearly two kilometres. A real search then came back with every result bunched
    /// between 2.2 and 3.0 km and nothing nearer — the shape a two-kilometre-stale origin produces.
    /// The assumption was wrong: people look for somewhere to pray *from a car*, which is exactly when
    /// they most need to.
    ///
    /// Thirty seconds is roughly four hundred metres at road speed and a handful of metres on foot,
    /// which sits inside the two-hundred-and-fifty-metre accuracy ceiling rather than dwarfing it.
    ///
    /// Applies to both paths that admit a fix. A cached position that fails this does not fail the
    /// request — `coordinate()` falls through and asks Core Location for a current one.
    nonisolated static let maximumFixAge: TimeInterval = 30

    private var manager: CLLocationManager?
    private var continuation: CheckedContinuation<DeviceFix, Error>?
    private var timeoutTask: Task<Void, Never>?

    // MARK: - What counts as a usable fix

    /// The single acceptance rule, applied identically to a cached fix and to one delivered by the
    /// delegate. Pure, so every boundary can be tested without Core Location running.
    ///
    /// A negative `horizontalAccuracy` means the coordinate is invalid rather than merely vague, and
    /// is the one value that must never be read as "extremely precise".
    nonisolated static func isUsable(
        _ coordinate: CLLocationCoordinate2D,
        horizontalAccuracy: CLLocationAccuracy,
        age: TimeInterval
    ) -> Bool {
        guard CLLocationCoordinate2DIsValid(coordinate) else { return false }
        guard horizontalAccuracy >= 0 else { return false }
        guard horizontalAccuracy <= maximumHorizontalAccuracy else { return false }
        guard age <= maximumFixAge else { return false }
        return true
    }

    /// A `CLLocation` reduced to a coordinate, or nil if it fails the rule above.
    ///
    /// Everything reaching this comes from Core Location and is therefore a physical device fix. A
    /// manually chosen city, a travel location and Home live in `SettingsStore` and have no route
    /// into Core Location at all, so there is nothing here that could quietly substitute one.
    nonisolated static func usableCoordinate(from location: CLLocation?) -> Coordinates? {
        usableFix(from: location)?.coordinates
    }

    /// The same rule as `usableCoordinate`, keeping the accuracy the position came with.
    nonisolated static func usableFix(from location: CLLocation?) -> DeviceFix? {
        guard let location else { return nil }
        let age = -location.timestamp.timeIntervalSinceNow
        guard isUsable(location.coordinate,
                       horizontalAccuracy: location.horizontalAccuracy,
                       age: age)
        else { return nil }
        return DeviceFix(
            coordinates: Coordinates(location.coordinate),
            horizontalAccuracy: location.horizontalAccuracy
        )
    }

    /// The single completion path. Every outcome goes through here, and the `continuation` being
    /// nilled first is what makes a second call a no-op — so a late delegate callback arriving after
    /// a timeout, or a success followed by an error, cannot resume twice.
    private func finish(_ result: Result<DeviceFix, Error>) {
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
        try await fix().coordinates
    }

    /// `coordinate()`, with the accuracy of the fix it returns.
    func fix() async throws -> DeviceFix {
        let probe = CLLocationManager()
        let status = probe.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            throw DeviceLocationError.permissionNotGranted
        }

        // The zero-wait path. Core Location keeps the most recent fix the system obtained, and if it
        // is recent and accurate enough by the rule above there is nothing to gain by asking for
        // another — the answer is already as good as the one we would wait for.
        //
        // This is what the reported indoor timeout looked like from the outside: the ordinary
        // location flow had just obtained a device fix, which the screen was showing, while this
        // request sat waiting for a new one and gave up. The same `probe` is reused rather than
        // creating a second manager, so this costs nothing.
        if let cached = Self.usableFix(from: probe.location) {
            return cached
        }

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<DeviceFix, Error>) in
                continuation = c

                let manager = CLLocationManager()
                manager.delegate = self
                manager.desiredAccuracy = Self.requestedAccuracy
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

            // The same rule the cached path uses, so a fix cannot be good enough to return from one
            // and not the other. Of what survives, the most accurate wins — deliberately not a
            // scoring system, just one filter and a minimum.
            let usable = candidates
                .filter {
                    Self.isUsable($0.coordinate, horizontalAccuracy: $0.accuracy, age: $0.age)
                }
                .min { $0.accuracy < $1.accuracy }

            if let usable {
                self.finish(.success(DeviceFix(
                    coordinates: Coordinates(usable.coordinate),
                    horizontalAccuracy: usable.accuracy
                )))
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
