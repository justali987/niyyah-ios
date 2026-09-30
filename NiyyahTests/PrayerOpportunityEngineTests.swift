import XCTest
@testable import Niyyah

/// Tests for the opportunity engine.
///
/// Two kinds of prayer context are used deliberately. Where the realism matters — the hours after
/// Isha, an ordinary afternoon — the context comes from **Rahmah's real prayer engine**, so these
/// tests exercise the same numbers the app does and cannot drift from it. Where exact arithmetic
/// matters — the boundary where a walk plus a buffer equals the time remaining — the context is a
/// hand-built fixture, because pinning an equality needs a controlled number rather than whatever
/// the astronomy happens to produce today.
///
/// Neither kind computes a prayer time. The fixtures set a marker instant directly; they do not
/// calculate when Asr begins, and nothing here is a second prayer engine.
final class PrayerOpportunityEngineTests: XCTestCase {

    // MARK: - Fixtures

    private let anchor = Date(timeIntervalSince1970: 1_750_000_000)

    /// A prayer context with an exact amount of time left. `PrayerAssistantSummary` reads
    /// `timeUntilNext` straight off the snapshot, so this is the honest way to control it.
    private func context(remaining: TimeInterval, tomorrow: Bool = false) -> PrayerAssistantSummary {
        let current = PrayerMoment(prayer: .dhuhr, time: anchor.addingTimeInterval(-3_600), dayOffset: 0)
        let next = PrayerMoment(
            prayer: tomorrow ? .fajr : .asr,
            time: anchor.addingTimeInterval(remaining),
            dayOffset: tomorrow ? 1 : 0
        )
        return PrayerAssistantSummary(
            snapshot: TimelineSnapshot(
                now: anchor,
                current: current,
                next: next,
                currentStart: current.time,
                progress: 0.5
            )
        )
    }

    private func space(_ id: String, straightLineMeters: Double) -> PrayerSpace {
        PrayerSpace(
            id: id,
            name: id,
            kind: .mosque,
            coordinates: Coordinates(latitude: 25.1972, longitude: 55.2744),
            straightLineDistanceMeters: straightLineMeters,
            source: .openStreetMap
        )
    }

    private func route(_ id: String, minutes: Double, routeMeters: Double = 500) -> PrayerSpaceRoute {
        PrayerSpaceRoute(
            prayerSpaceID: id,
            walkingDuration: minutes * 60,
            routeDistanceMeters: routeMeters
        )
    }

    private func input(
        prayer: PrayerAssistantSummary?,
        candidates: [PrayerSpace],
        routes: [PrayerSpace.ID: PrayerSpaceRoute] = [:],
        buffer: Int = PrayerOpportunityEngine.defaultArrivalBufferMinutes
    ) -> PrayerOpportunityInput {
        PrayerOpportunityInput(
            now: anchor,
            prayer: prayer,
            candidates: candidates,
            routes: routes,
            arrivalBufferMinutes: buffer
        )
    }

    // MARK: - 1. Comfortable margin

    func testAShortWalkWithPlentyOfTimeIsComfortable() {
        // 7 minute walk, 40 minutes left, 10 minute buffer → 23 minutes of slack.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 40 * 60),
                candidates: [space("a", straightLineMeters: 380)],
                routes: ["a": route("a", minutes: 7)]
            )
        )

        guard case .comfortableMargin(let facts) = result else {
            return XCTFail("expected comfortableMargin, got \(result)")
        }
        XCTAssertEqual(facts.space.id, "a")
        XCTAssertEqual(facts.walkingDuration, 7 * 60)
        XCTAssertEqual(facts.context.remainingTime, 40 * 60)
        XCTAssertEqual(facts.context.arrivalBuffer, 10 * 60)
        XCTAssertEqual(facts.slack, 23 * 60, "40 − 7 − 10")
        XCTAssertTrue(result.fitsBeforeNextMarker)
    }

    // MARK: - 2. Tight margin

    func testAWalkThatEatsIntoTheBufferIsLimited() {
        // 7 minute walk, 12 minutes left. The walk fits; the buffer does not.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 12 * 60),
                candidates: [space("a", straightLineMeters: 380)],
                routes: ["a": route("a", minutes: 7)]
            )
        )

        guard case .limitedMargin(let facts) = result else {
            return XCTFail("expected limitedMargin, got \(result)")
        }
        XCTAssertEqual(facts.slack, -5 * 60, "the buffer is five minutes short")
        XCTAssertTrue(result.fitsBeforeNextMarker, "it still fits before the marker")
    }

    // MARK: - 3. Walk longer than the time left

    func testAWalkLongerThanTheTimeRemaining() {
        // The real field measurement: 46 minutes of walking, 20 minutes left.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 20 * 60),
                candidates: [space("a", straightLineMeters: 841)],
                routes: ["a": route("a", minutes: 46, routeMeters: 3_400)]
            )
        )

        guard case .walkExceedsRemainingTime(let facts) = result else {
            return XCTFail("expected walkExceedsRemainingTime, got \(result)")
        }
        XCTAssertEqual(facts.walkingDuration, 46 * 60)
        XCTAssertEqual(facts.context.remainingTime, 20 * 60)
        XCTAssertFalse(result.fitsBeforeNextMarker)
    }

    // MARK: - 4. No route

    func testSpacesWithNoRouteAreNamedButGetNoWalkingTime() {
        let spaces = [
            space("near", straightLineMeters: 200),
            space("far", straightLineMeters: 900),
        ]
        let result = PrayerOpportunityEngine.assess(
            input(prayer: context(remaining: 30 * 60), candidates: spaces)
        )

        guard case .nearbySpaceWithoutRoute(let nearest, let ctx) = result else {
            return XCTFail("expected nearbySpaceWithoutRoute, got \(result)")
        }
        XCTAssertEqual(nearest.id, "near", "nearest by straight line, the only distance there is")
        XCTAssertEqual(ctx.remainingTime, 30 * 60, "the timing is still known and worth explaining")
        XCTAssertNil(result.facts, "and there is no walking duration to be found anywhere")
        XCTAssertFalse(result.fitsBeforeNextMarker, "nothing verified, so nothing is claimed to fit")
    }

    func testOnlyTheRoutedCandidatesCanBeChosen() {
        // Two spaces, one routed. The routed one is chosen even though it is further away, because
        // it is the only walk anybody has actually measured.
        let spaces = [
            space("unrouted-near", straightLineMeters: 120),
            space("routed-far", straightLineMeters: 1_100),
        ]
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 60 * 60),
                candidates: spaces,
                routes: ["routed-far": route("routed-far", minutes: 14)]
            )
        )
        XCTAssertEqual(result.facts?.space.id, "routed-far")
    }

    // MARK: - 5. No spaces

    func testNoCandidatesAtAll() {
        let result = PrayerOpportunityEngine.assess(
            input(prayer: context(remaining: 30 * 60), candidates: [])
        )
        XCTAssertEqual(result, .noNearbySpaces)
        XCTAssertNil(result.context, "there is nothing to explain about a walk nobody can take")
    }

    // MARK: - 6. No prayer context

    func testNoPrayerContextShortCircuitsEverything() {
        // Checked before candidates: without a marker to measure against, having somewhere to walk
        // to says nothing about whether there is time to walk there.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: nil,
                candidates: [space("a", straightLineMeters: 100)],
                routes: ["a": route("a", minutes: 2)]
            )
        )
        XCTAssertEqual(result, .noPrayerContext)
        XCTAssertNil(result.facts)
        XCTAssertNil(result.context)
    }

    // MARK: - 7. The farther place with the shorter walk

    func testTheChosenSpaceIsTheShortestWalkNotTheNearestLine() {
        // The field test's own numbers: 841 m was a 46 minute walk, 959 m was 30.
        let spaces = [
            space("841", straightLineMeters: 841),
            space("959", straightLineMeters: 959),
        ]
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "841": route("841", minutes: 46, routeMeters: 3_400),
            "959": route("959", minutes: 30, routeMeters: 2_200),
        ]
        let result = PrayerOpportunityEngine.assess(
            input(prayer: context(remaining: 90 * 60), candidates: spaces, routes: routes)
        )

        XCTAssertEqual(result.facts?.space.id, "959")
        XCTAssertEqual(result.facts?.walkingDuration, 30 * 60)
        XCTAssertGreaterThan(
            result.facts!.space.straightLineDistanceMeters,
            spaces[0].straightLineDistanceMeters,
            "the chosen space is the further of the two, and that is correct"
        )
    }

    func testTheChosenSpaceAlwaysMatchesTheTopOfTheDisplayedList() {
        // The property that stops the explanation naming a different place from the one highlighted
        // on screen: both go through PrayerSpaceRouting.displayOrder.
        let spaces = (1...6).map { space("s\($0)", straightLineMeters: Double($0) * 200) }
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "s2": route("s2", minutes: 25),
            "s4": route("s4", minutes: 6),
            "s5": route("s5", minutes: 18),
        ]
        let result = PrayerOpportunityEngine.assess(
            input(prayer: context(remaining: 120 * 60), candidates: spaces, routes: routes)
        )
        let displayed = PrayerSpaceRouting.displayOrder(spaces, routes: routes)

        XCTAssertEqual(result.facts?.space.id, "s4")
        XCTAssertEqual(result.facts?.space.id, displayed.first?.id, "engine and list agree, by construction")
    }

    // MARK: - 8. Buffer boundaries

    func testTheBufferBoundaryIsInclusiveOfComfortable() {
        // walk + buffer == remaining exactly. The buffer fits, so it is comfortable, and slack is 0.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 17 * 60),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7)],
                buffer: 10
            )
        )
        guard case .comfortableMargin(let facts) = result else {
            return XCTFail("expected comfortableMargin at the boundary, got \(result)")
        }
        XCTAssertEqual(facts.slack, 0)
    }

    func testOneSecondPastTheBoundaryBecomesLimited() {
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 17 * 60 - 1),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7)],
                buffer: 10
            )
        )
        guard case .limitedMargin = result else {
            return XCTFail("expected limitedMargin one second past the boundary, got \(result)")
        }
    }

    func testAWalkExactlyEqualToTheTimeRemainingStillFits() {
        // walk == remaining: it fits, with none of the buffer left. Not `exceeds`.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 7 * 60),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7)]
            )
        )
        guard case .limitedMargin(let facts) = result else {
            return XCTFail("expected limitedMargin, got \(result)")
        }
        XCTAssertEqual(facts.slack, -10 * 60, "the whole buffer is gone, but the walk fits")
    }

    func testOneSecondMoreWalkingThanTimeLeftExceeds() {
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 7 * 60),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7 + 1.0 / 60)]
            )
        )
        guard case .walkExceedsRemainingTime = result else {
            return XCTFail("expected walkExceedsRemainingTime, got \(result)")
        }
    }

    func testAZeroBufferCollapsesTheMiddleState() {
        // A coherent consequence of having exactly one constant: with no buffer there is nothing for
        // a walk to eat into, so a walk either fits or it does not.
        let fits = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 7 * 60),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7)],
                buffer: 0
            )
        )
        guard case .comfortableMargin(let facts) = fits else {
            return XCTFail("expected comfortableMargin with no buffer, got \(fits)")
        }
        XCTAssertEqual(facts.slack, 0)
        XCTAssertEqual(facts.context.arrivalBuffer, 0)
    }

    func testANegativeBufferIsClampedRatherThanInvertingTheLogic() {
        // A negative buffer would otherwise make a tight walk look comfortable by adding time that
        // does not exist.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 8 * 60),
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 7)],
                buffer: -30
            )
        )
        XCTAssertEqual(result.facts?.context.arrivalBuffer, 0)
        guard case .comfortableMargin = result else {
            return XCTFail("expected the clamped-to-zero behaviour, got \(result)")
        }
    }

    // MARK: - 9. After Isha, with the real engine

    func testAfterIshaTheNextMarkerIsTomorrowsFajrAndThereIsAmpleTime() {
        // Rahmah's own engine, Dubai, late evening — no fixture. This is the case that would break
        // if the engine ever stopped supplying tomorrow's markers, and the one the example wording
        // in the brief describes ("Fajr in 8h 37m").
        let engine = NiyyahEngine()
        let ctx = SharedPrayerContext(location: .placeholder)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Dubai")!
        var components = DateComponents()
        (components.year, components.month, components.day) = (2026, 7, 20)
        (components.hour, components.minute) = (22, 30)
        let now = calendar.date(from: components)!

        let summary = PrayerAssistantSummary(snapshot: engine.snapshot(now: now, context: ctx))
        XCTAssertTrue(summary.nextIsTomorrow, "after Isha, next belongs to tomorrow")
        XCTAssertEqual(summary.next.prayer, .fajr)

        let result = PrayerOpportunityEngine.assess(
            PrayerOpportunityInput(
                now: now,
                prayer: summary,
                candidates: [space("a", straightLineMeters: 380)],
                routes: ["a": route("a", minutes: 7)]
            )
        )

        guard case .comfortableMargin(let facts) = result else {
            return XCTFail("expected comfortableMargin overnight, got \(result)")
        }
        XCTAssertTrue(facts.context.nextIsTomorrow)
        XCTAssertEqual(facts.context.nextMarker.prayer, .fajr)
        XCTAssertGreaterThan(facts.context.remainingTime, 4 * 3_600, "hours, not minutes")
        XCTAssertEqual(
            facts.context.remainingTime, summary.timeUntilNext, accuracy: 0.001,
            "taken from the prayer engine, never recomputed from `now`"
        )
    }

    // MARK: - Explainability and determinism

    func testRemainingTimeIsTakenFromThePrayerEngineNotRecomputed() {
        // `now` in the input is deliberately inconsistent with the marker time. The engine must
        // report the prayer engine's own `timeUntilNext` regardless, because that is the number
        // Today's countdown shows.
        let summary = context(remaining: 25 * 60)
        let result = PrayerOpportunityEngine.assess(
            PrayerOpportunityInput(
                now: anchor.addingTimeInterval(9_999),
                prayer: summary,
                candidates: [space("a", straightLineMeters: 300)],
                routes: ["a": route("a", minutes: 5)]
            )
        )
        XCTAssertEqual(result.facts?.context.remainingTime, 25 * 60)
        XCTAssertEqual(result.facts?.context.assessedAt, anchor.addingTimeInterval(9_999),
                       "`now` is recorded for the explanation, and used for nothing else")
    }

    func testTheSameInputAlwaysGivesTheSameOutcome() {
        let spaces = (1...5).map { space("s\($0)", straightLineMeters: Double($0) * 150) }
        let routes: [PrayerSpace.ID: PrayerSpaceRoute] = [
            "s1": route("s1", minutes: 12),
            "s3": route("s3", minutes: 12),
            "s5": route("s5", minutes: 4),
        ]
        let one = input(prayer: context(remaining: 45 * 60), candidates: spaces, routes: routes)
        let outcomes = (1...25).map { _ in PrayerOpportunityEngine.assess(one) }
        XCTAssertEqual(Set(outcomes.map { $0.facts?.space.id ?? "-" }).count, 1,
                       "no dictionary iteration order leaking into the answer")
        XCTAssertEqual(outcomes.first?.facts?.space.id, "s5")
    }

    func testEveryOutcomeExposesEnoughToExplainItself() {
        // The UI must never need to recompute anything to describe a result.
        let result = PrayerOpportunityEngine.assess(
            input(
                prayer: context(remaining: 30 * 60),
                candidates: [space("a", straightLineMeters: 380)],
                routes: ["a": route("a", minutes: 7)]
            )
        )
        guard let facts = result.facts else { return XCTFail("expected facts, got \(result)") }
        XCTAssertEqual(facts.space.id, "a")
        XCTAssertEqual(facts.context.nextMarker.prayer, .asr)
        XCTAssertEqual(facts.walkingDuration, 7 * 60)
        XCTAssertEqual(facts.context.remainingTime, 30 * 60)
        XCTAssertEqual(facts.context.arrivalBuffer, 10 * 60)
        XCTAssertEqual(facts.slack, 13 * 60)
    }
}
