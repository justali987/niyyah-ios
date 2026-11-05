import XCTest
import Foundation
@testable import Niyyah

/// Tests for the Family section: the daily-limit ledger (the one rule a parent depends on), the
/// settings migration, the parent-gate guarantees, and the catalog's integrity.
final class FamilyTests: XCTestCase {

    // MARK: - Watch ledger

    func testLedgerAccumulatesWithinADay() {
        var ledger = FamilyWatchLedger.empty
        ledger = ledger.recording(60, on: "2026-07-27")
        ledger = ledger.recording(30, on: "2026-07-27")
        XCTAssertEqual(ledger.secondsWatched, 90)
        XCTAssertEqual(ledger.remainingSeconds(limitMinutes: 2, on: "2026-07-27"), 30)
    }

    func testLedgerResetsOnANewDay() {
        var ledger = FamilyWatchLedger.empty
        ledger = ledger.recording(900, on: "2026-07-27")
        XCTAssertFalse(ledger.hasTimeLeft(limitMinutes: 15, on: "2026-07-27"))
        // Read on the next day: the old total must not carry over.
        XCTAssertTrue(ledger.hasTimeLeft(limitMinutes: 15, on: "2026-07-28"))
        XCTAssertEqual(ledger.remainingSeconds(limitMinutes: 15, on: "2026-07-28"), 900)
    }

    func testLedgerZeroLimitMeansNoLimit() {
        var ledger = FamilyWatchLedger.empty
        ledger = ledger.recording(10_000, on: "2026-07-27")
        XCTAssertTrue(ledger.hasTimeLeft(limitMinutes: 0, on: "2026-07-27"))
        XCTAssertEqual(ledger.remainingSeconds(limitMinutes: 0, on: "2026-07-27"), .infinity)
    }

    func testLedgerLoweredLimitNeverGoesNegative() {
        // A parent lowering the limit below what's already been watched must read as "none left",
        // not a negative balance that would need to be "paid off" tomorrow.
        var ledger = FamilyWatchLedger.empty
        ledger = ledger.recording(1200, on: "2026-07-27")
        XCTAssertEqual(ledger.remainingSeconds(limitMinutes: 10, on: "2026-07-27"), 0)
    }

    func testLedgerIgnoresNegativeRecordings() {
        var ledger = FamilyWatchLedger.empty
        ledger = ledger.recording(-50, on: "2026-07-27")
        XCTAssertEqual(ledger.secondsWatched, 0)
    }

    @MainActor
    func testTrackerPersistsAndRestoresThroughInjectedDefaults() {
        let suiteName = "test.niyyah.family.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let tz = TimeZone(identifier: "Asia/Dubai")!
        let now = Date(timeIntervalSince1970: 1_785_000_000)

        let tracker = FamilyWatchTracker(defaults: defaults)
        tracker.record(seconds: 120, timeZone: tz, now: now)

        // A fresh tracker over the same defaults (an app relaunch) must see the same total.
        let relaunched = FamilyWatchTracker(defaults: defaults)
        XCTAssertEqual(relaunched.remainingSeconds(limitMinutes: 15, timeZone: tz, now: now), 15 * 60 - 120)

        relaunched.resetToday(timeZone: tz, now: now)
        XCTAssertEqual(relaunched.remainingSeconds(limitMinutes: 15, timeZone: tz, now: now), 15 * 60)
    }

    // MARK: - Preferences

    func testFamilyPreferencesDefaultsAreConservative() {
        let prefs = FamilyPreferences()
        XCTAssertFalse(prefs.isEnabled, "The section must be invisible until a parent enables it")
        XCTAssertEqual(prefs.dailyLimitMinutes, 15, "Enabling must come with a limit already set, not unlimited")
        XCTAssertFalse(prefs.requirePrayerLogged)
    }

    func testPersistedSettingsDecodesWithoutFamilyKey() throws {
        // Settings JSON persisted before the Family section existed must still decode (same
        // migration rule as every field added after v1 — see PreferencesTests).
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(PersistedSettings.default)) as! [String: Any]
        XCTAssertNotNil(json.removeValue(forKey: "family"))
        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
        XCTAssertFalse(decoded.family.isEnabled)
        XCTAssertEqual(decoded.family.dailyLimitMinutes, 15)
    }

    func testFamilyPreferencesCodableRoundTrip() throws {
        let prefs = FamilyPreferences(
            isEnabled: true,
            dailyLimitMinutes: 30,
            requirePrayerLogged: true,
            narrationEnabled: false,
            ageFilter: .young
        )
        let data = try JSONEncoder().encode(prefs)
        let decoded = try JSONDecoder().decode(FamilyPreferences.self, from: data)
        XCTAssertEqual(prefs, decoded)
    }

    // MARK: - Parent gate

    func testParentGateAnswersAlwaysHaveTwoDigits() {
        // Single-digit answers would be guessable by a child mashing one key; the factor pairs are
        // chosen so this can't happen. Sampling repeatedly covers every pair in practice.
        for _ in 0..<200 {
            let challenge = ParentGateChallenge.random()
            XCTAssertGreaterThanOrEqual(challenge.answer, 10)
            XCTAssertLessThanOrEqual(challenge.answer, 99)
        }
    }

    func testParentGateQuestionSpellsNumbersAsWords() {
        // The gate's whole mechanism is that pre-readers can recognise numerals but not read words.
        // A digit leaking into the question would defeat it.
        for _ in 0..<200 {
            let question = String(localized: ParentGateChallenge.random().question)
            XCTAssertNil(question.rangeOfCharacter(from: .decimalDigits),
                         "Gate question must not contain digits: \(question)")
        }
    }

    // MARK: - Catalog integrity

    func testClipIDsAreUnique() {
        let ids = FamilyLibrary.clips.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testEveryClipHasStepsAndSensibleDuration() {
        for clip in FamilyLibrary.clips {
            XCTAssertFalse(clip.steps.isEmpty, "\(clip.id) has no steps")
            XCTAssertGreaterThanOrEqual(clip.duration, 15, "\(clip.id) is too short to be a clip")
            XCTAssertLessThanOrEqual(clip.duration, 120, "\(clip.id) exceeds the short-clip promise")
            for step in clip.steps {
                XCTAssertGreaterThan(step.seconds, 0)
            }
        }
    }

    func testStepIDsAreSequentialWithinEachClip() {
        // The player derives "current step" from cumulative durations and animates on step id;
        // duplicated ids within a clip would break the transition and the dots.
        for clip in FamilyLibrary.clips {
            XCTAssertEqual(clip.steps.map(\.id), Array(0..<clip.steps.count), "\(clip.id) step ids not sequential")
        }
    }

    func testPopulatedSeriesNeverIncludesAnEmptyShelf() {
        for filter in ClipAgeFilter.allCases {
            for series in FamilyLibrary.populatedSeries(matching: filter) {
                XCTAssertFalse(FamilyLibrary.clips(in: series, matching: filter).isEmpty)
            }
        }
    }

    func testAgeFilterPartitionsTheCatalog() {
        let all = FamilyLibrary.clips.count
        let young = FamilyLibrary.clips.filter { $0.ageBand.matches(.young) }.count
        let older = FamilyLibrary.clips.filter { $0.ageBand.matches(.older) }.count
        XCTAssertEqual(young + older, all)
        XCTAssertGreaterThan(young, 0)
        XCTAssertGreaterThan(older, 0)
    }

    func testSceneDurationDerivesFromSteps() {
        guard let clip = FamilyLibrary.clip(id: "ready.wudu-steps") else {
            return XCTFail("wudu clip missing")
        }
        XCTAssertEqual(clip.duration, clip.steps.reduce(0) { $0 + $1.seconds })
    }

    // MARK: - Bundled animations

    func testEveryReferencedLottieAnimationIsBundled() {
        // A `lottie:` name in the catalog with no matching file in the app bundle would silently
        // render the fallback symbol forever — legal at runtime, but always a mistake in the
        // catalog. These tests are hosted by the app, so Bundle.main here IS the app bundle the
        // player loads from.
        for clip in FamilyLibrary.clips {
            for step in clip.steps {
                guard let name = step.lottie else { continue }
                XCTAssertFalse(name.isEmpty, "\(clip.id) step \(step.id) has an empty lottie name")
                XCTAssertNotNil(
                    Bundle.main.url(forResource: name, withExtension: "lottie"),
                    "\(clip.id) step \(step.id) references '\(name).lottie' but it is not in the app bundle"
                )
            }
        }
    }

    func testAtLeastOneStepCarriesAnAnimation() {
        // Guards against the catalog and the bundle drifting apart in the other direction — if the
        // assets are removed wholesale (or renamed), this fails rather than the section quietly
        // reverting to symbols everywhere.
        let animated = FamilyLibrary.clips.flatMap(\.steps).compactMap(\.lottie)
        XCTAssertGreaterThanOrEqual(Set(animated).count, 5)
    }

    // MARK: - Remote clips (licensed video)

    func testRemoteClipsAlwaysCarryHTTPSAndACredit() {
        // No remote clips exist yet; this pins the rules for the day one is added: streamed over
        // TLS, and visibly credited — content someone else made is never shown uncredited.
        for clip in FamilyLibrary.clips {
            if case .remote(let url, _) = clip.source {
                XCTAssertEqual(url.scheme, "https", "\(clip.id) must stream over https")
                XCTAssertFalse((clip.credit ?? "").isEmpty, "\(clip.id) has no credit line")
                XCTAssertGreaterThan(clip.duration, 0, "\(clip.id) must declare its duration")
            }
        }
    }

    func testSceneClipsCarryNoCredit() {
        for clip in FamilyLibrary.clips {
            if case .scene = clip.source {
                XCTAssertNil(clip.credit, "\(clip.id) is Niyyah's own content and should not credit anyone")
            }
        }
    }

    // MARK: - Localisation coverage

    private static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Every string the parent gate shows must exist in Arabic. This is not cosmetic: the gate is
    /// the only way into Family settings, so an untranslated question locks an Arabic-reading
    /// parent out of the daily limit and the switch that hides the section.
    ///
    /// `testParentGateQuestionSpellsNumbersAsWords` cannot catch this, and no test could while it
    /// resolved strings the normal way — `String(localized:)` returns the *test host's* locale, so
    /// a missing Arabic key reads back as perfectly good English. This reads the file instead.
    ///
    /// The required keys are derived from the code rather than retyped. The question's key comes
    /// from `LocalizedStringResource.key`, which is what the interpolation actually built, so
    /// rewording the question fails this test instead of silently losing its translation.
    func testArabicCoversEveryStringTheParentGateNeeds() throws {
        let arabic = try Self.repositoryFile("Niyyah/Resources/ar.lproj/Localizable.strings")

        // `spelled` has no key accessor, so its output is only the key when the host is English.
        try XCTSkipUnless(ParentGateChallenge.spelled(7) == "seven",
                          "Test host is not English, so the gate's keys cannot be read back.")

        var required = Set<String>()
        for _ in 0..<200 { required.insert(ParentGateChallenge.random().question.key) }
        for n in 0...9 { required.insert(ParentGateChallenge.spelled(n)) }
        // Literals in ParentGateView with no accessor to derive them from.
        required.formUnion(["For a grown-up", "Not now", "Delete"])

        let missing = required.filter { !arabic.contains("\"\($0)\" = ") }.sorted()
        XCTAssertTrue(
            missing.isEmpty,
            "Niyyah/Resources/ar.lproj/Localizable.strings is missing \(missing.count) key(s) the "
                + "parent gate needs: \(missing.joined(separator: ", ")). Without them the gate "
                + "shows English text to an Arabic reader, who then cannot reach Family settings."
        )
    }

    private static func repositoryFile(_ path: String) throws -> String {
        guard let text = try? String(contentsOf: repositoryRoot.appendingPathComponent(path),
                                     encoding: .utf8) else {
            throw XCTSkip("\(path) is not readable from the test host")
        }
        return text
    }
}
