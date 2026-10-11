import Foundation

/// Where and when a nearby search was made from. Kept with its results so they can be judged later.
///
/// A list of places and walking times is only an answer to "what is near *here*, *now*". Without the
/// "here" and "now" attached there is nothing to compare against, and the list keeps looking current
/// long after the person holding the phone has moved on.
struct SearchProvenance: Equatable, Sendable {
    /// The physical device coordinate the search and its walking routes were computed from.
    let origin: Coordinates
    /// How sure Core Location was of `origin`, as a radius in metres. Movement can only be told from
    /// location error when both ends of the comparison say how uncertain they are.
    let originAccuracy: Double
    /// When that coordinate was obtained. Recorded before the provider and routing calls, so slow
    /// network responses make results look older, never younger.
    let obtainedAt: Date
}

/// Why previously found places stopped being shown.
enum ResultExpiry: Equatable, Sendable {
    case elapsedTime
    case movement
}

/// The rule for when nearby results, walking routes and the guidance built on them stop being
/// trustworthy.
///
/// The initial fix is already held to a maximum age and accuracy by `TransientCoordinateRequest`.
/// That only vouches for the moment the search began. These limits cover what happens afterwards.
///
/// The thresholds are judgement calls, recorded here so they can be argued with:
///
/// - **Five minutes.** A backstop for when nothing could observe movement. At road speed it is
///   several kilometres, so it is not what protects a driver: while results are on screen they are
///   re-checked against a fresh position every `monitoringInterval`, and again on returning to the
///   app. On foot five minutes is roughly 400 m, about what the engine's 10-minute arrival buffer
///   allows for, and long enough that someone reading a list is not thrown out of it.
/// - **Two hundred metres, beyond uncertainty.** Two accepted fixes can each be out by up to 250 m,
///   so a phone that has not moved can report centres 500 m apart. Movement therefore only counts
///   once the distance between the centres exceeds both fixes' accuracy radii *plus* this margin,
///   which is to say once the uncertainty regions are clear of each other by a real displacement.
///   Two hundred metres is about a two-and-a-half-minute walk: enough to change which place is
///   nearest and how long each walk takes, small enough to notice before a car is out of the
///   district.
///
/// Time is checked whenever results are read. Movement can only be checked when a fresh position is
/// supplied, which is why it is an input here rather than something this type goes and gets.
enum NearbySearchFreshness {
    static let maximumAge: TimeInterval = 5 * 60
    static let maximumMovementMeters: Double = 200

    /// How often results that are on screen are compared with where the phone is now. A one-shot
    /// fix every thirty seconds, only while results are displayed — at most ten per search.
    static let monitoringInterval: Duration = .seconds(30)

    /// The reason these results should no longer be shown, or nil while they are still trustworthy.
    ///
    /// A clock that has gone backwards (negative age) cannot be reasoned about, so it expires the
    /// results rather than treating them as brand new. `currentFix` is nil when no fresh position is
    /// known; that never expires anything on its own, because not knowing is not evidence of
    /// movement. The time limit is what bounds that case.
    static func expiry(
        for provenance: SearchProvenance,
        now: Date,
        currentFix: DeviceFix? = nil
    ) -> ResultExpiry? {
        let age = now.timeIntervalSince(provenance.obtainedAt)
        if age < 0 || age > maximumAge { return .elapsedTime }

        if let currentFix {
            let separation = PrayerSpace.straightLineDistanceMeters(
                from: provenance.origin,
                to: currentFix.coordinates
            )
            let uncertainty = usableAccuracy(provenance.originAccuracy)
                + usableAccuracy(currentFix.horizontalAccuracy)
            if separation > uncertainty + maximumMovementMeters { return .movement }
        }
        return nil
    }

    /// A missing, negative or non-finite accuracy cannot be trusted to be small, so it is read as
    /// the worst an accepted fix may be. Overstating uncertainty delays an expiry; understating it
    /// would expire results for a phone that never moved.
    private static func usableAccuracy(_ accuracy: Double) -> Double {
        guard accuracy.isFinite, accuracy >= 0 else {
            return TransientCoordinateRequest.maximumHorizontalAccuracy
        }
        return accuracy
    }
}
