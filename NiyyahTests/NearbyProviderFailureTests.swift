import XCTest
@testable import Niyyah

/// Regression tests for the bug that cost a TestFlight build: a throttled Overpass response reported
/// to the user as "check your connection".
///
/// The status was being discarded (`let (data, _)`), so a 429's HTML body went into `JSONDecoder`,
/// threw a decoding error, and came out the other end as a connectivity message. These pin the three
/// causes apart so the next device run can say which actually happened.
///
/// No network and no stubbed `URLSession`: the status rule and the decoder are separate static
/// functions precisely so both can be exercised against constructed values.
final class NearbyProviderFailureTests: XCTestCase {

    private let endpoint = URL(string: "https://overpass-api.de/api/interpreter")!

    private func response(_ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: endpoint, statusCode: status, httpVersion: nil, headerFields: nil)!
    }

    private let validPayload = """
    {"elements":[
      {"type":"way","id":1,"center":{"lat":25.20,"lon":55.27},
       "tags":{"amenity":"place_of_worship","religion":"muslim","name":"Al Noor Mosque"}}
    ]}
    """

    // MARK: - 1. A good response still works

    func testATwoHundredWithAValidPayloadStillSucceeds() throws {
        XCTAssertNoThrow(try MusallaService.validateStatus(of: response(200)))

        let places = try MusallaService.decodePlaces(from: Data(validPayload.utf8))
        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places[0].name, "Al Noor Mosque")
    }

    func testTheWholeTwoHundredRangeIsAccepted() {
        for status in [200, 201, 204, 299] {
            XCTAssertNoThrow(try MusallaService.validateStatus(of: response(status)), "\(status)")
        }
    }

    // MARK: - 2. A refusal becomes the service-busy path

    func testANonTwoHundredResponseIsRefusedBeforeDecodingIsAttempted() {
        // The statuses Overpass actually answers with when it throttles or is overloaded — both of
        // which I saw from this endpoint while diagnosing.
        for status in [301, 400, 403, 406, 429, 500, 503, 504] {
            do {
                try MusallaService.validateStatus(of: response(status))
                XCTFail("status \(status) should have been refused")
            } catch {
                XCTAssertEqual(
                    NearbyPrayerSpacesModel.Failure.classifying(error), .providerRefused,
                    "status \(status) must reach the user as a busy service, not a bad connection"
                )
            }
        }
    }

    func testAResponseThatIsNotHTTPAtAllIsRefused() {
        let notHTTP = URLResponse(url: endpoint, mimeType: nil,
                                  expectedContentLength: 0, textEncodingName: nil)
        XCTAssertThrowsError(try MusallaService.validateStatus(of: notHTTP)) { error in
            XCTAssertEqual(NearbyPrayerSpacesModel.Failure.classifying(error), .providerRefused)
        }
    }

    // MARK: - 3. Bad data on a good status stays distinguishable from a refusal

    func testMalformedJSONOnATwoHundredIsItsOwnFailureNotARefusal() {
        // This is the case that used to swallow the refusal. A 429's HTML body produced exactly this
        // error, which is why the two must never map to the same message again.
        let html = Data("<html><body>rate_limited</body></html>".utf8)
        XCTAssertNoThrow(try MusallaService.validateStatus(of: response(200)),
                         "the status is fine — only the body is wrong")

        XCTAssertThrowsError(try MusallaService.decodePlaces(from: html)) { error in
            let failure = NearbyPrayerSpacesModel.Failure.classifying(error)
            XCTAssertEqual(failure, .providerUnexpectedData)
            XCTAssertNotEqual(failure, .providerRefused, "the whole point of this milestone")
            XCTAssertNotEqual(failure, .providerFailed)
        }
    }

    // MARK: - 4. A real network failure keeps the connectivity wording

    func testATransportFailureRemainsTheConnectivityPath() {
        for code in [URLError.notConnectedToInternet, .timedOut, .networkConnectionLost,
                     .cannotFindHost, .dataNotAllowed] {
            XCTAssertEqual(
                NearbyPrayerSpacesModel.Failure.classifying(URLError(code)), .providerFailed,
                "\(code)"
            )
        }
    }

    func testAnUnrecognisedErrorGetsTheVaguestWordingRatherThanAGuess() {
        // Naming a cause on no evidence is the mistake that hid the original bug.
        struct Mystery: Error {}
        XCTAssertEqual(NearbyPrayerSpacesModel.Failure.classifying(Mystery()), .providerFailed)
    }

    func testTheThreeCausesAreAllDistinctFromOneAnother() {
        struct Mystery: Error {}
        let refused = NearbyPrayerSpacesModel.Failure.classifying(MusallaServiceError.invalidResponse)
        let badData = NearbyPrayerSpacesModel.Failure.classifying(
            DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "x"))
        )
        let transport = NearbyPrayerSpacesModel.Failure.classifying(Mystery())
        // Three causes, three messages — otherwise the next device run tells us nothing.
        XCTAssertNotEqual(refused, badData)
        XCTAssertNotEqual(badData, transport)
        XCTAssertNotEqual(refused, transport)
    }
}

// MARK: - Model behaviour

private struct CountingFailingService: PrayerSpaceService {
    final class Log: @unchecked Sendable { var calls = 0 }
    var log = Log()
    var error: any Error

    func nearby(coordinates: Coordinates, radiusMeters: Int) async throws -> [PrayerSpace] {
        log.calls += 1
        throw error
    }
}

private struct StubRoutingService: PrayerSpaceRoutingService {
    func walkingRoutes(
        for spaces: [PrayerSpace],
        from origin: Coordinates
    ) async -> [PrayerSpace.ID: PrayerSpaceRoute] { [:] }
}

@MainActor
final class NearbyProviderFailureModelTests: XCTestCase {

    private let here = Coordinates(latitude: 25.1972, longitude: 55.2744)
    private let anchor = Date(timeIntervalSince1970: 1_750_000_000)

    private func prayerContext() -> PrayerAssistantSummary {
        let current = PrayerMoment(prayer: .dhuhr, time: anchor.addingTimeInterval(-3_600), dayOffset: 0)
        let next = PrayerMoment(prayer: .maghrib, time: anchor.addingTimeInterval(1_800), dayOffset: 0)
        return PrayerAssistantSummary(
            snapshot: TimelineSnapshot(now: anchor, current: current, next: next,
                                       currentStart: current.time, progress: 0.5)
        )
    }

    func testARefusalReachesTheModelAsProviderRefused() async {
        let model = NearbyPrayerSpacesModel()
        let service = CountingFailingService(error: MusallaServiceError.invalidResponse)

        await model.search(coordinate: { self.here }, service: service, routing: StubRoutingService())

        XCTAssertEqual(model.state, .failed(.providerRefused))
    }

    func testMalformedDataReachesTheModelAsUnexpectedData() async {
        let model = NearbyPrayerSpacesModel()
        let decoding = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "bad"))
        let service = CountingFailingService(error: decoding)

        await model.search(coordinate: { self.here }, service: service, routing: StubRoutingService())

        XCTAssertEqual(model.state, .failed(.providerUnexpectedData))
    }

    // MARK: - 5. Retry really retries

    func testSearchAgainIssuesAFreshProviderRequest() async {
        // `Search again` calls straight back into `search`, and the only guard is on `.searching`.
        // A failed state must not latch the button into doing nothing.
        let service = CountingFailingService(error: MusallaServiceError.invalidResponse)
        let model = NearbyPrayerSpacesModel()

        await model.search(coordinate: { self.here }, service: service, routing: StubRoutingService())
        XCTAssertEqual(service.log.calls, 1)
        XCTAssertEqual(model.state, .failed(.providerRefused))

        await model.search(coordinate: { self.here }, service: service, routing: StubRoutingService())
        XCTAssertEqual(service.log.calls, 2, "the retry reached the provider, not a cached failure")
    }

    // MARK: - 6. The opportunity integration is untouched by any of this

    func testNoFailureStateProducesAnOpportunity() async {
        // Each failure must leave the opportunity block silent. A provider problem already has its
        // own wording on screen; a second, competing explanation of the same thing would be worse
        // than saying nothing.
        for error in [
            MusallaServiceError.invalidResponse as any Error,
            DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "bad")),
            URLError(.notConnectedToInternet),
        ] {
            let model = NearbyPrayerSpacesModel()
            await model.search(
                coordinate: { self.here },
                service: CountingFailingService(error: error),
                routing: StubRoutingService()
            )

            let opportunity = model.opportunity(for: prayerContext(), now: anchor)
            XCTAssertEqual(opportunity, .noNearbySpaces, "\(error)")
            XCTAssertNil(opportunity.facts, "no facts, so no walking time anywhere")
            XCTAssertTrue(model.results.isEmpty)
        }
    }
}
