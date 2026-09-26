import Foundation
import CoreLocation
import CoreMotion

/// Drives the Qibla compass. Heading (true north) comes from Core Location; a coarse device-tilt
/// signal comes from Core Motion so the UI can nudge the user to "lay the phone flat" for a steadier
/// reading. Publishes an accuracy value the view turns into the confidence states ("Good accuracy",
/// "Move away from metal", "Calibrate").
///
/// Same Swift 6 pattern as `LocationService`: `@MainActor` class, `nonisolated` delegate methods that
/// extract only `Sendable` doubles before hopping to the main actor.
@MainActor
@Observable
final class HeadingService: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let motion = CMMotionManager()

    /// Degrees clockwise from **true** north (0…360), or nil until a valid reading arrives.
    ///
    /// Smoothed, not raw. The magnetometer jitters by a few degrees even when the phone is still, and
    /// rendering that directly makes the qibla needle visibly twitch — the design handoff calls for
    /// damping it. Smoothing is done as a vector average (below) rather than on the number itself,
    /// because averaging degrees naively breaks across the 359°→0° wrap.
    private(set) var heading: Double?
    /// Reading accuracy in degrees; negative means invalid/uncalibrated.
    private(set) var headingAccuracy: Double = -1
    /// True when `heading` is measured from **true** north. False means CoreLocation could not supply
    /// a true heading and we are showing magnetic north instead, which is off by the local magnetic
    /// declination — ~2° in Dubai, but 15–20° in parts of North America and New Zealand. The Qibla
    /// bearing is computed from true north, so the difference is a real pointing error and the UI has
    /// to admit to it rather than keep claiming "Good accuracy".
    private(set) var isTrueNorth = false
    /// Approximate tilt from flat, in degrees (0 = lying flat). From Core Motion gravity.
    private(set) var deviceTilt: Double = 0
    private(set) var isRunning = false

    let isSupported: Bool

    override init() {
        isSupported = CLLocationManager.headingAvailable()
        super.init()
        manager.delegate = self
        manager.headingFilter = 1 // degrees between updates
        // Coarse is deliberate. Location is running here only so CoreLocation can work out the local
        // magnetic declination (see `start()`); a kilometre is far more precision than declination
        // needs, and the cheapest fix is the one that doesn't wake the GPS.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func start() {
        guard isSupported, !isRunning else { return }
        isRunning = true
        // `startUpdatingLocation` is not optional here, despite this class never reading a location.
        // CLHeading.trueHeading is only valid while location updates are running — without it the
        // property stays at -1 and we silently fall back to magnetic north, which is a different
        // reference frame from the Qibla bearing. That was the bug: a confidently-drawn needle,
        // "Good accuracy" in the pill, and the whole dial rotated by the local declination.
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
        startMotion()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
        motion.stopDeviceMotionUpdates()
    }

    /// Tears the whole sensor session down and builds it again.
    ///
    /// Two reasons this exists. CoreLocation only offers its figure-8 calibration UI on its own
    /// heuristics, which don't reliably re-trigger once a session is already delivering bad
    /// readings; a fresh start re-enters those heuristics. And iOS suspends sensor updates while
    /// the app is backgrounded — coming back to the foreground does not resume them on its own, and
    /// `start()` is a no-op at that point because `isRunning` is still true, so the needle simply
    /// sits frozen. That was a real, reproducible freeze, not a theoretical one.
    ///
    /// Restarts location and motion as well as heading, rather than heading alone: after a suspend
    /// all three are stale, and a heading-only restart leaves `trueHeading` at -1 because the
    /// location session it depends on is no longer live.
    func restart() {
        stop()
        heading = nil
        headingAccuracy = -1
        isTrueNorth = false
        // Drop the smoothing state too, so the first reading after a restart is taken as-is rather
        // than being averaged against a stale pre-restart direction.
        smoothedX = nil
        smoothedY = nil
        start()
    }

    // MARK: - Heading delegate (nonisolated)

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let trueHeading = newHeading.trueHeading
        let magneticHeading = newHeading.magneticHeading
        let accuracy = newHeading.headingAccuracy
        Task { @MainActor in
            self.headingAccuracy = accuracy
            // Prefer true north (needed for a Qibla bearing measured from true north); fall back to
            // magnetic if true isn't available (location denied, or no fix yet). The fallback is
            // recorded, not hidden — `isTrueNorth` is what lets the Qibla screen say the reading is
            // approximate instead of asserting an accuracy it doesn't have.
            if trueHeading >= 0 {
                self.isTrueNorth = true
                self.apply(reading: trueHeading)
            } else if magneticHeading >= 0 {
                self.isTrueNorth = false
                self.apply(reading: magneticHeading)
            }
        }
    }

    /// Required by the delegate now that location updates are running. Nothing here needs the
    /// coordinates — `SettingsStore` owns location — but CoreLocation will not deliver a valid
    /// `trueHeading` unless a location session is live, so the updates are the point, not the values.
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    /// Exponential moving average over the heading's unit vector, so the 359°→0° boundary is handled
    /// correctly (averaging the raw degrees there would swing the needle the long way round the dial).
    /// The first reading is taken as-is so the needle doesn't visibly ease in from an arbitrary start.
    private func apply(reading degrees: Double) {
        let radians = degrees * .pi / 180
        let x = cos(radians)
        let y = sin(radians)

        if let smoothedX, let smoothedY {
            self.smoothedX = smoothedX + Self.smoothingFactor * (x - smoothedX)
            self.smoothedY = smoothedY + Self.smoothingFactor * (y - smoothedY)
        } else {
            smoothedX = x
            smoothedY = y
        }

        guard let smoothedX, let smoothedY else { return }
        let angle = atan2(smoothedY, smoothedX) * 180 / .pi
        heading = angle < 0 ? angle + 360 : angle
    }

    /// How much each new reading moves the average. Low enough to kill jitter, high enough that the
    /// needle still tracks a deliberate turn without feeling laggy.
    ///
    /// No `@ObservationIgnored` on the static: the `@Observable` macro only rewrites *instance* stored
    /// properties, so the attribute is meaningless there — and applying it anyway is a compile error.
    private static let smoothingFactor = 0.15
    @ObservationIgnored private var smoothedX: Double?
    @ObservationIgnored private var smoothedY: Double?

    /// Let the system present its figure-8 calibration overlay when it decides it's needed.
    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
        true
    }

    // MARK: - Core Motion tilt

    private func startMotion() {
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 0.1
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            // Angle between the phone's screen-normal and vertical: 0° when lying perfectly flat.
            let gravityZ = data.gravity.z
            let clamped = min(1, max(-1, -gravityZ))
            let tilt = acos(clamped) * 180 / .pi
            Task { @MainActor in self.deviceTilt = tilt }
        }
    }
}
