import Foundation

/// Where and when a nearby search was made from. Kept with its results so they can be judged later.
///
/// A list of places and walking times is only an answer to "what is near *here*, *now*". Without the
/// "here" and "now" attached there is nothing to compare against, and the list keeps looking current
/// long after the person holding the phone has moved on.
struct SearchProvenance: Equatable, Sendable {
    /// The physical device coordinate the search and its walking routes were computed from.
    let origin: Coordinates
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
/// - **Five minutes.** On foot that is roughly 400 m, which already changes a walking time by about
///   as much as the arrival buffer (`PrayerOpportunityEngine.defaultArrivalBufferMinutes`) allows
///   for. Prayer timing is minute-scale, so guidance older than this can flip from "enough time" to
///   "too late" without anything on screen changing. Long enough that a person reading a list is not
///   thrown out of it; short enough that it is not the answer to a different question.
/// - **Three hundred metres.** Deliberately above the 250 m accuracy ceiling for an accepted fix
///   (`TransientCoordinateRequest.maximumHorizontalAccuracy`), so ordinary jitter between two
///   admitted fixes cannot expire a result by itself. Past it, the nearest place and every walking
///   time may genuinely have changed.
///
/// Time is checked whenever results are read. Movement can only be checked when a fresh position is
/// supplied, which is why it is an input here rather than something this type goes and gets.
enum NearbySearchFreshness {
    static let maximumAge: TimeInterval = 5 * 60
    static let maximumMovementMeters: Double = 300

    /// The reason these results should no longer be shown, or nil while they are still trustworthy.
    ///
    /// A clock that has gone backwards (negative age) cannot be reasoned about, so it expires the
    /// results rather than treating them as brand new. `currentPosition` is nil when no fresh
    /// position is known; that never expires anything on its own, because not knowing is not evidence
    /// of movement. The time limit is what bounds that case.
    static func expiry(
        for provenance: SearchProvenance,
        now: Date,
        currentPosition: Coordinates? = nil
    ) -> ResultExpiry? {
        let age = now.timeIntervalSince(provenance.obtainedAt)
        if age < 0 || age > maximumAge { return .elapsedTime }

        if let currentPosition {
            let moved = PrayerSpace.straightLineDistanceMeters(
                from: provenance.origin,
                to: currentPosition
            )
            if moved > maximumMovementMeters { return .movement }
        }
        return nil
    }
}
