import XCTest
@testable import Niyyah

// MARK: - Stubs

private struct StubSpaceService: PrayerSpaceService {
    final class Log: @unchecked Sendable { var calls = 0 }
    var log = Log()
    var spaces: [PrayerSpace]
    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        log.calls += 1
        return spaces
    }
}

private struct StubRoutingService: PrayerSpaceRoutingService {
    var known: [PrayerSpace.ID: PrayerSpaceRoute] = [:]
    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] {
        let asked = Set(spaces.map(\.id))
        return known.filter { asked.contains($0.key) }
    }
}

/// Tests for bringing Prayer Intelligence onto Today.
///
/// The two things that can go wrong here are both invisible in a screenshot: searching twice for one
/// question, and searching at all without being asked. Both are pinned below.
@MainActor
final class TodayPrayerIntelligenceTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let anchor = Date(timeIntervalSince1970: 1_750_000_000)

    private func prayerContext(remaining: TimeInterval = 40 * 60) -> PrayerAssistantSummary {
        let current = PrayerMoment(prayer: .dhuhr, time: anchor.addingTimeInterval(-3_600), dayOffset: 0)
        let next = PrayerMoment(prayer: .asr, time: anchor.addingTimeInterval(remaining), dayOffset: 0)
        return PrayerAssistantSummary(
            snapshot: TimelineSnapshot(now: anchor, current: current, next: next,
                                       currentStart: current.time, progress: 0.5)
        )
    }

    private func space(_ id: String, name: String, meters: Double) -> PrayerSpace {
        PrayerSpace(id: id, name: name, kind: .mosque, coordinates: here,
                    straightLineDistanceMeters: meters, source: .openStreetMap)
    }

    // MARK: - One shared instance

    func testTodayAndPrayerAssistantShareOneSearch() async {
        // Both screens read `AppModel.nearbyPrayerSpaces`. A search started from either is the one
        // the other shows — no second Overpass call for the same question.
        let model = AppModel.preview
        let service = StubSpaceService(spaces: [space("a", name: "Masjid Aysha", meters: 501)])
        let routing = StubRoutingService(known: [
            "a": PrayerSpaceRoute(prayerSpaceID: "a", walkingDuration: 13 * 60, routeDistanceMeters: 600)
        ])

        await model.nearbyPrayerSpaces.search(
            coordinate: { self.here }, service: service, routing: routing
        )

        XCTAssertEqual(service.log.calls, 1)
        XCTAssertEqual(model.nearbyPrayerSpaces.results.map(\.name), ["Masjid Aysha"])
        XCTAssertEqual(model.nearbyPrayerSpaces.route(for: model.nearbyPrayerSpaces.results[0])?.walkingMinutes, 13)
    }

    func testNavigatingBetweenScreensDoesNotSearchAgain() async {
        // The failure this guards: Today searches, the user taps "See nearby places", and the detail
        // screen — holding its own model — searches a second time from the same spot.
        let model = AppModel.preview
        let service = StubSpaceService(spaces: [space("a", name: "Masjid Aysha", meters: 501)])

        await model.nearbyPrayerSpaces.search(
            coordinate: { self.here }, service: service, routing: StubRoutingService()
        )
        XCTAssertEqual(service.log.calls, 1)

        // Reading the shared model again — which is all opening the detail screen does — performs
        // no further work.
        let resultsAgain = model.nearbyPrayerSpaces.results
        let opportunityAgain = model.nearbyPrayerSpaces.opportunity(for: prayerContext(), now: anchor)

        XCTAssertEqual(service.log.calls, 1, "reading the shared result must not re-search")
        XCTAssertEqual(resultsAgain.count, 1)
        XCTAssertNotNil(opportunityAgain.context)
    }

    func testTheSharedModelStartsIdleAndSearchesNothingOnItsOwn() {
        // Holding the model does no work. Nothing in AppModel searches on launch.
        let model = AppModel.preview
        XCTAssertEqual(model.nearbyPrayerSpaces.state, .idle)
        XCTAssertTrue(model.nearbyPrayerSpaces.results.isEmpty)
        XCTAssertTrue(model.nearbyPrayerSpaces.routes.isEmpty)
    }

    func testAnIdleModelProducesNoOpportunity() {
        // Today renders the prompt, not a verdict, before anyone has searched.
        let model = AppModel.preview
        let opportunity = model.nearbyPrayerSpaces.opportunity(for: prayerContext(), now: anchor)
        XCTAssertEqual(opportunity, .noNearbySpaces)
        XCTAssertNil(opportunity.facts)
    }

    // MARK: - What Today would show

    func testTheCardSummarisesTheSameChoiceTheDetailScreenRanksFirst() async {
        // Today names one place. It must be the one the full list puts at the top, or the two
        // screens disagree about what is nearest on foot.
        let model = AppModel.preview
        let spaces = [space("841", name: "Far Mosque", meters: 841),
                      space("959", name: "Masjid Aysha", meters: 959)]
        let routing = StubRoutingService(known: [
            "841": PrayerSpaceRoute(prayerSpaceID: "841", walkingDuration: 46 * 60, routeDistanceMeters: 3_400),
            "959": PrayerSpaceRoute(prayerSpaceID: "959", walkingDuration: 30 * 60, routeDistanceMeters: 2_200),
        ])

        await model.nearbyPrayerSpaces.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: spaces),
            routing: routing
        )

        let opportunity = model.nearbyPrayerSpaces.opportunity(for: prayerContext(remaining: 120 * 60), now: anchor)
        let displayed = PrayerSpaceRouting.displayOrder(
            model.nearbyPrayerSpaces.results, routes: model.nearbyPrayerSpaces.routes
        )

        XCTAssertEqual(opportunity.facts?.space.name, "Masjid Aysha")
        XCTAssertEqual(opportunity.facts?.space.id, displayed.first?.id)
        XCTAssertEqual(opportunity.facts?.walkingMinutes, 30)
    }

    func testNoWalkingTimeIsShownWhenNoRouteCameBack() async {
        let model = AppModel.preview
        await model.nearbyPrayerSpaces.search(
            coordinate: { self.here },
            service: StubSpaceService(spaces: [space("a", name: "Masjid Aysha", meters: 501)]),
            routing: StubRoutingService(known: [:])
        )
        let opportunity = model.nearbyPrayerSpaces.opportunity(for: prayerContext(), now: anchor)

        guard case .nearbySpaceWithoutRoute = opportunity else {
            return XCTFail("expected nearbySpaceWithoutRoute, got \(opportunity)")
        }
        XCTAssertNil(opportunity.facts, "no facts means the card has no minutes to print")
    }
}

// MARK: - The feature flag

final class PrayerIntelligenceFlagTests: XCTestCase {

    func testAFreshInstallHasItOn() {
        // Nothing stored anywhere: the feature is available without anyone finding a toggle first.
        XCTAssertTrue(PrayerIntelligencePreferences().isEnabled)
        XCTAssertTrue(PersistedSettings.default.prayerIntelligence.isEnabled)
    }

    func testAStoredTrueStaysTrue() throws {
        let decoded = try JSONDecoder().decode(
            PrayerIntelligencePreferences.self, from: Data(#"{"isEnabled":true}"#.utf8)
        )
        XCTAssertTrue(decoded.isEnabled)
    }

    func testAStoredFalseIsNotOverruledByTheNewDefault() throws {
        // Somebody who turned it off wrote `false` down. A default is what happens when nothing was
        // chosen — it is not permission to reverse a choice that was.
        let decoded = try JSONDecoder().decode(
            PrayerIntelligencePreferences.self, from: Data(#"{"isEnabled":false}"#.utf8)
        )
        XCTAssertFalse(decoded.isEnabled)
    }

    func testSettingsWrittenBeforeTheFieldExistedGetTheNewDefault() throws {
        // An install from a build that predates the key has stored no preference at all, so it is
        // treated like a fresh one.
        let decoded = try JSONDecoder().decode(
            PrayerIntelligencePreferences.self, from: Data("{}".utf8)
        )
        XCTAssertTrue(decoded.isEnabled)
    }

    func testARealStoredOptOutSurvivesTheNewDefault() throws {
        // The case this whole change risks: somebody already turned the feature off, and a new
        // default must not quietly switch it back on for them.
        //
        // Built by rewriting one key of a real settings blob rather than decoding a minimal object —
        // `PersistedSettings` decodes its core keys non-optionally, so `{}` throws `keyNotFound` and
        // would prove nothing about this.
        var json = try JSONSerialization.jsonObject(
            with: JSONEncoder().encode(PersistedSettings.default)
        ) as! [String: Any]
        json["prayerIntelligence"] = ["isEnabled": false]

        let decoded = try JSONDecoder().decode(
            PersistedSettings.self, from: JSONSerialization.data(withJSONObject: json)
        )
        XCTAssertFalse(decoded.prayerIntelligence.isEnabled, "an explicit opt-out is preserved")

        // And the rest of their settings came through untouched.
        XCTAssertEqual(decoded.prayer.method, PersistedSettings.default.prayer.method)
        XCTAssertEqual(decoded.notifications, PersistedSettings.default.notifications)
    }

    func testTheFlagRoundTrips() throws {
        for value in [true, false] {
            let data = try JSONEncoder().encode(PrayerIntelligencePreferences(isEnabled: value))
            let back = try JSONDecoder().decode(PrayerIntelligencePreferences.self, from: data)
            XCTAssertEqual(back.isEnabled, value)
        }
    }
}

// MARK: - Sunrise wording on the dial

final class CountdownDialWordingTests: XCTestCase {

    func testOnlyASalahIsAnnouncedAsTheNextPrayer() {
        // The dial's label follows `isSalah`. Sunrise is a real marker and is still shown — what
        // changes is that it is not called a prayer.
        XCTAssertFalse(Prayer.sunrise.isSalah, "the engine's own classification, unchanged")
        for prayer in [Prayer.fajr, .dhuhr, .asr, .maghrib, .isha] {
            XCTAssertTrue(prayer.isSalah, "\(prayer) is one of the five")
        }
        XCTAssertEqual(Prayer.allCases.filter { !$0.isSalah }, [.sunrise],
                       "sunrise is the only marker the dial words differently")
    }
}
