import Foundation

/// Everything the opportunity engine is allowed to reason from.
///
/// A plain value, assembled by the caller from things the app already holds. The engine reads this
/// and nothing else: no clock of its own, no location lookup, no prayer calculation, no routing
/// request. That is what makes its answer reproducible — the same input gives the same result
/// forever, which is the only way an explanation of that result can be trusted.
struct PrayerOpportunityInput: Equatable, Sendable {

    /// When the assessment was made. Recorded for explanation, **not** used to compute how long is
    /// left — see `PrayerOpportunityContext.remainingTime` for why that distinction matters.
    let now: Date

    /// The prayer context from Rahmah's one prayer engine, or nil when there is none.
    ///
    /// Nil is genuinely rare: `PrayerAssistantSummary.next` is non-optional because the engine
    /// supplies tomorrow's markers precisely so it never runs out after Isha. So this is nil only
    /// when there is no timetable at all — not merely because a prayer has passed.
    let prayer: PrayerAssistantSummary?

    /// Nearby prayer spaces, in whatever order the provider returned them (nearest-first).
    let candidates: [PrayerSpace]

    /// Walking routes for whichever candidates could be routed. A missing key means no route, and
    /// the engine will not invent one.
    let routes: [PrayerSpace.ID: PrayerSpaceRoute]

    /// Minutes to leave between arriving and having actually begun to pray. The single timing
    /// assumption in the whole feature — see `PrayerOpportunityEngine.defaultArrivalBufferMinutes`.
    let arrivalBufferMinutes: Int

    init(
        now: Date,
        prayer: PrayerAssistantSummary?,
        candidates: [PrayerSpace],
        routes: [PrayerSpace.ID: PrayerSpaceRoute],
        arrivalBufferMinutes: Int = PrayerOpportunityEngine.defaultArrivalBufferMinutes
    ) {
        self.now = now
        self.prayer = prayer
        self.candidates = candidates
        self.routes = routes
        self.arrivalBufferMinutes = arrivalBufferMinutes
    }
}

/// The timing facts an assessment was made against, carried on every outcome that had a prayer
/// context to work from.
///
/// Exposed so a screen can explain the result — "23 minutes left, a 7 minute walk" — without
/// recomputing any of it. A UI that recalculated these would be a second implementation of the same
/// logic, free to disagree with the engine while claiming to describe it.
struct PrayerOpportunityContext: Equatable, Sendable {

    /// The next marker, as the prayer engine named it. Reasoning stops at the *start of the next
    /// marker*, which is a fact the engine supplies. It is deliberately not treated as the end of the
    /// current prayer's validity — that depends on madhhab and on distinctions Rahmah's timetable
    /// does not encode, so the engine makes no claim about it.
    let nextMarker: PrayerMoment

    /// True after Isha, where the next marker is tomorrow's Fajr.
    let nextIsTomorrow: Bool

    /// Seconds until `nextMarker`, taken **straight from `PrayerAssistantSummary.timeUntilNext`**.
    ///
    /// Never recomputed as `nextMarker.time - now`. Both would be defensible on their own, but
    /// having both in the codebase means two numbers that can disagree, and then the countdown on
    /// Today and the margin in Prayer Assistant drift apart by a second or two and nobody can say
    /// which is right. One source of truth is the whole point.
    let remainingTime: TimeInterval

    /// The buffer, in seconds, that this assessment used.
    let arrivalBuffer: TimeInterval

    /// When the assessment was made.
    let assessedAt: Date
}

/// A prayer space, a verified walk to it, and the timing it was judged against.
struct PrayerOpportunityFacts: Equatable, Sendable {

    let context: PrayerOpportunityContext

    /// The candidate with the shortest verified walk. Not a recommendation: Rahmah does not know
    /// whether someone wants jamaah, whether they have been before, or whether they can cross the
    /// road in between. It is the shortest measured walk from where they are standing, and that is
    /// all it is presented as.
    let space: PrayerSpace

    /// Seconds, from the routing service. Never estimated from a pace.
    let walkingDuration: TimeInterval

    /// How much of the buffer survives the walk. Negative means the buffer is eaten into; below
    /// `-arrivalBuffer` means the walk itself is longer than the time left.
    var slack: TimeInterval {
        context.remainingTime - walkingDuration - context.arrivalBuffer
    }

    /// The walk in whole minutes, by the same rule a result row uses, so a sentence describing the
    /// walk and the row showing it can never print different numbers.
    var walkingMinutes: Int {
        PrayerSpaceRoute.walkingMinutes(for: walkingDuration)
    }
}

/// What the engine concluded.
///
/// Six states, each a statement of fact rather than an instruction. None of them says a prayer will
/// be missed, that a prayer ends at a particular time, that a place is best, or that the user must
/// leave — those are all claims Rahmah's data does not support, and the names here are chosen so
/// that a UI would have to work hard to imply any of them.
enum PrayerOpportunity: Equatable, Sendable {

    /// No prayer context at all. Nothing can be said about time.
    case noPrayerContext

    /// A prayer context, but no prayer spaces found nearby. A statement about the map data, not
    /// about the street.
    case noNearbySpaces

    /// Spaces were found, but none could be routed. The nearest by straight line is named; there is
    /// deliberately no walking duration in this case's payload, so no ETA can be shown for it.
    case nearbySpaceWithoutRoute(nearest: PrayerSpace, context: PrayerOpportunityContext)

    /// The shortest walk fits, with the whole buffer left over.
    case comfortableMargin(PrayerOpportunityFacts)

    /// The shortest walk fits before the next marker, but eats into the buffer.
    case limitedMargin(PrayerOpportunityFacts)

    /// The shortest walk is longer than the time remaining before the next marker. A fact about
    /// walking and clocks — not a claim that a prayer has been or will be missed.
    case walkExceedsRemainingTime(PrayerOpportunityFacts)

    /// The facts behind this outcome, where there are any.
    var facts: PrayerOpportunityFacts? {
        switch self {
        case .comfortableMargin(let f), .limitedMargin(let f), .walkExceedsRemainingTime(let f):
            f
        case .noPrayerContext, .noNearbySpaces, .nearbySpaceWithoutRoute:
            nil
        }
    }

    /// The timing context, where there was one.
    var context: PrayerOpportunityContext? {
        switch self {
        case .nearbySpaceWithoutRoute(_, let context):
            context
        case .comfortableMargin(let f), .limitedMargin(let f), .walkExceedsRemainingTime(let f):
            f.context
        case .noPrayerContext, .noNearbySpaces:
            nil
        }
    }

    /// True when a verified walk fits before the next marker, comfortably or not.
    var fitsBeforeNextMarker: Bool {
        switch self {
        case .comfortableMargin, .limitedMargin: true
        case .noPrayerContext, .noNearbySpaces, .nearbySpaceWithoutRoute, .walkExceedsRemainingTime: false
        }
    }
}
