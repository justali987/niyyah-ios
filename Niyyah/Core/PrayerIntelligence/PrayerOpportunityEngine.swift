import Foundation

/// Answers one practical question: can this person realistically reach somewhere to pray before the
/// next prayer marker?
///
/// Pure. No MapKit, no Core Location, no CloudKit, no network, no persistence, no notifications, no
/// SwiftUI — values in, a value out. It imports Foundation for `Date` and nothing else.
///
/// ## It calculates nothing that already exists
///
/// Two numbers could each be re-derived here, and neither is:
///
/// - **How long is left** comes from `PrayerAssistantSummary.timeUntilNext`, which is the prayer
///   engine's own arithmetic. `now` is carried through for the explanation but never used to
///   recompute it. Recomputing would put a second answer in the codebase, and Today's countdown and
///   this margin would then differ by a second or two with nothing to say which was right.
/// - **Which space is the shortest walk** comes from `PrayerSpaceRouting.displayOrder`, the same
///   ordering the results list uses. So the space this engine names is always the row shown at the
///   top of that list. Sorting again here would let the two disagree, and an explanation that names
///   a different place from the one highlighted on screen is worse than no explanation.
///
/// ## One timing assumption, in one place
///
/// `arrivalBufferMinutes` is the only threshold in the feature, and it produces all three margin
/// states rather than needing a second constant to separate "comfortable" from "tight":
///
/// ```
/// walk + buffer <= remaining        → comfortableMargin
/// walk <= remaining < walk + buffer → limitedMargin
/// walk > remaining                  → walkExceedsRemainingTime
/// ```
///
/// ## What it will not say
///
/// The engine reasons only as far as the **start of the next marker**, because that is a fact the
/// prayer engine supplies. It never treats that instant as the end of the current prayer's validity:
/// that depends on madhhab and on distinctions Rahmah's timetable does not encode. So there is no
/// state here meaning "you will miss Asr", none meaning "Asr ends in 12 minutes", none naming a best
/// mosque, and none telling anyone to leave now. Every outcome is a statement about walking and
/// clocks, which is all the data supports.
enum PrayerOpportunityEngine {

    /// Minutes between arriving somewhere and having actually begun to pray.
    ///
    /// Ten, deliberately on the generous side. It is not walking time — the routing service already
    /// measured that — it is finding the entrance, finding the prayer room inside a mall that has
    /// one on every level, taking off shoes, making wudu. Anyone who has looked for the prayer room
    /// in a shopping centre knows ten minutes is not padding.
    ///
    /// Being generous here makes the engine say "limited margin" more often and "comfortable" less
    /// often, which is the direction to err in: telling someone they have time when they do not is
    /// the failure that costs them a prayer. One constant, one place to change it.
    static let defaultArrivalBufferMinutes = 10

    /// Assesses one opportunity.
    ///
    /// Deterministic and total: every input produces exactly one outcome, and the same input always
    /// produces the same one.
    static func assess(_ input: PrayerOpportunityInput) -> PrayerOpportunity {
        guard let prayer = input.prayer else { return .noPrayerContext }
        guard !input.candidates.isEmpty else { return .noNearbySpaces }

        let context = PrayerOpportunityContext(
            nextMarker: prayer.next,
            nextIsTomorrow: prayer.nextIsTomorrow,
            // The prayer engine's own number. Not `prayer.next.time - input.now`.
            remainingTime: prayer.timeUntilNext,
            // Clamped, so a nonsensical negative buffer degrades to no buffer rather than inverting
            // the comparisons and reporting a tight walk as comfortable.
            arrivalBuffer: TimeInterval(max(0, input.arrivalBufferMinutes) * 60),
            assessedAt: input.now
        )

        // The same order the results list shows, so the space named here is the row at the top of it.
        let ordered = PrayerSpaceRouting.displayOrder(input.candidates, routes: input.routes)

        guard let chosen = ordered.first(where: { input.routes[$0.id] != nil }),
              let route = input.routes[chosen.id]
        else {
            // Spaces, but nothing verified. The nearest by straight line is worth naming; a walking
            // time for it is not something to guess, and this case carries no field to guess it into.
            guard let nearest = ordered.first else { return .noNearbySpaces }
            return .nearbySpaceWithoutRoute(nearest: nearest, context: context)
        }

        let facts = PrayerOpportunityFacts(
            context: context,
            space: chosen,
            walkingDuration: route.walkingDuration
        )

        if route.walkingDuration > context.remainingTime {
            return .walkExceedsRemainingTime(facts)
        }
        if route.walkingDuration + context.arrivalBuffer > context.remainingTime {
            return .limitedMargin(facts)
        }
        return .comfortableMargin(facts)
    }
}
