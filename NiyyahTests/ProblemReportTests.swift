import XCTest
@testable import Niyyah

/// Arabic is written with `\u{...}` escapes throughout rather than literal glyphs. The subject of
/// these tests is which codepoints end up where, and a literal would make the test depend on the
/// file's encoding surviving every editor it passes through — the one thing it must not depend on.
final class ProblemReportTests: XCTestCase {

    // Lam, then the marks that sit on it.
    private let lam: Unicode.Scalar = "\u{0644}"
    private let shadda = "\u{0651}"
    private let kasra = "\u{0650}"
    private let fatha = "\u{064E}"

    private func context(
        area: ProblemReport.Area = .quranReader,
        reason: ProblemReport.Reason = .diacriticsWrong,
        surah: Int? = 18,
        ayah: Int? = 23,
        arabic: String? = nil
    ) -> ProblemReport.Context {
        ProblemReport.Context(
            area: area,
            reason: reason,
            surah: surah,
            ayah: ayah,
            scriptRequested: "uthmani",
            scriptShown: "uthmani",
            arabic: arabic,
            fontName: "Amiri Quran",
            fontSize: 21,
            fontScale: 1,
            lineSpacing: 7,
            appVersion: "1.0",
            appBuild: "12",
            systemVersion: "26.1",
            deviceModel: "iPhone15,2",
            locale: "en_AE"
        )
    }

    // MARK: - Clusters

    func testMarksAttachToThePrecedingLetterNotTheFollowingOne() {
        let text = "\(lam)\(shadda)\(kasra)\(lam)"
        let clusters = ProblemReport.clusters(in: text)

        XCTAssertEqual(clusters.count, 2, "Two letters, so two clusters, however many marks there are")
        XCTAssertEqual(clusters[0].marks.map(\.value), [0x0651, 0x0650])
        XCTAssertTrue(clusters[1].marks.isEmpty, "The second lam carries nothing")
    }

    func testMarkOrderIsPreserved() {
        // Order is not cosmetic: shadda-then-kasra and kasra-then-shadda are different inputs to the
        // shaper, and a report that silently sorted them would destroy the evidence it exists to carry.
        let text = "\(lam)\(shadda)\(kasra)"
        XCTAssertEqual(ProblemReport.clusters(in: text).first?.marks.map(\.value), [0x0651, 0x0650])

        let reversed = "\(lam)\(kasra)\(shadda)"
        XCTAssertEqual(ProblemReport.clusters(in: reversed).first?.marks.map(\.value), [0x0650, 0x0651])
    }

    func testAMarkWithNoLetterBeforeItIsDropped() {
        // It cannot be the subject of a positioning rule, so it is not evidence of one failing.
        XCTAssertTrue(ProblemReport.clusters(in: "\(shadda)\(kasra)").isEmpty)
    }

    // MARK: - Mark stacks

    func testOnlyStacksOfTwoOrMoreMarksAreReported() {
        // A single mark cannot be mispositioned *relative to another mark*, which is the defect this
        // list exists to expose. Including singles would bury the suspects in 123,396 plain fathas.
        let text = "\(lam)\(fatha)\(lam)\(shadda)\(kasra)\(lam)"
        let stacks = ProblemReport.markStacks(in: text)

        XCTAssertEqual(stacks.count, 1)
        XCTAssertTrue(stacks[0].contains("U+0651"))
        XCTAssertTrue(stacks[0].contains("U+0650"))
    }

    func testAStackIsReportedAsBothGlyphsAndCodepoints() throws {
        let stacks = ProblemReport.markStacks(in: "\(lam)\(shadda)\(kasra)")
        let line = try XCTUnwrap(stacks.first)

        // The codepoints are what settle a diagnosis; the glyphs are what let a human confirm they
        // are looking at the same thing.
        XCTAssertTrue(line.contains("U+0644 U+0651 U+0650"), line)

        // Scalars, not `contains(String(lam))`. A base letter and its marks are one grapheme
        // cluster — lam+shadda+kasra is a single Character — and `String.contains` compares
        // Characters, so it looks for a *bare* lam and finds none. The glyph is present; the
        // assertion was asking at the wrong level. That is the very distinction `clusters(in:)` is
        // built on, so a test that got it wrong was asserting the opposite of the design.
        XCTAssertTrue(line.unicodeScalars.contains(lam), line)
    }

    func testTheStackListIsCapped() {
        let one = "\(lam)\(shadda)\(kasra)"
        let many = String(repeating: one, count: 30)

        XCTAssertEqual(ProblemReport.markStacks(in: many).count, 12, "Default cap")
        XCTAssertEqual(ProblemReport.markStacks(in: many, limit: 3).count, 3)
    }

    func testTheBodySaysWhenTheStackListWasTruncated() {
        let many = String(repeating: "\(lam)\(shadda)\(kasra)", count: 30)
        let body = ProblemReport.body(context(arabic: many))

        // "12 of 30", never a bare "12" — otherwise the report reads as though the ayah contained
        // twelve stacks and the rest were fine.
        XCTAssertTrue(body.contains("mark stacks (12 of 30)"), body)
    }

    func testTheBodyGivesAPlainCountWhenNothingWasTruncated() {
        let body = ProblemReport.body(context(arabic: "\(lam)\(shadda)\(kasra)"))
        XCTAssertTrue(body.contains("mark stacks (1)"), body)
    }

    func testAnAyahWithNoStacksSaysSoRatherThanOmittingTheSection() {
        // An absent section is ambiguous — it could mean "no stacks" or "this report is an old
        // schema". "none" is neither.
        let body = ProblemReport.body(context(arabic: "\(lam)\(fatha)"))
        XCTAssertTrue(body.contains("mark stacks (0)"), body)
        XCTAssertTrue(body.contains("none"), body)
    }

    // MARK: - The body

    func testTheBodyCarriesThePlaceAndTheTypesetting() {
        let body = ProblemReport.body(context(arabic: "\(lam)\(shadda)\(kasra)"))

        XCTAssertTrue(body.contains("surah: 18"), body)
        XCTAssertTrue(body.contains("ayah: 23"), body)
        XCTAssertTrue(body.contains("font: Amiri Quran"), body)
        XCTAssertTrue(body.contains("reason: diacritics-wrong"), body)
        XCTAssertTrue(body.contains("app: 1.0 (12)"), body)
        XCTAssertTrue(body.contains("ios: 26.1"), body)
    }

    func testWholeNumbersAreNotWrittenWithADecimalPoint() {
        let body = ProblemReport.body(context(arabic: "\(lam)\(fatha)"))
        XCTAssertTrue(body.contains("font-size: 21"), body)
        XCTAssertFalse(body.contains("font-size: 21.0"), body)
    }

    func testAnAppWideReportCarriesNoPlaceSection() {
        let body = ProblemReport.body(
            context(area: .app, reason: .athan, surah: nil, ayah: nil, arabic: nil)
        )

        XCTAssertFalse(body.contains("--- place ---"), body)
        XCTAssertFalse(body.contains("--- text as rendered ---"), body)
        XCTAssertTrue(body.contains("area: app"), body)
        XCTAssertTrue(body.contains("--- build ---"), body)
    }

    func testTheSchemaIsStated() {
        // A parser reading a report from an older build needs to know which shape it is holding.
        XCTAssertTrue(ProblemReport.body(context()).contains("schema: \(ProblemReport.schema)"))
    }

    // MARK: - The subject

    func testTheSubjectIsTaggedAndNamesThePlace() {
        let subject = ProblemReport.subject(context())
        XCTAssertTrue(subject.hasPrefix(ProblemReport.subjectTag), subject)
        XCTAssertTrue(subject.contains("18:23"), subject)
        XCTAssertTrue(subject.contains("diacritics-wrong"), subject)
    }

    func testAnAppWideSubjectNamesTheAreaInsteadOfAnAyah() {
        let subject = ProblemReport.subject(context(area: .app, reason: .athan, surah: nil, ayah: nil))
        XCTAssertTrue(subject.contains("app"), subject)
        XCTAssertFalse(subject.contains(":"), "No ayah to name, so no colon-separated reference")
    }

    // MARK: - The draft

    func testTheMailtoURLEncodesCharactersThatWouldTruncateTheDraft() throws {
        let url = try XCTUnwrap(ProblemReport.mailtoURL(
            address: "reports@example.com",
            subject: "a & b",
            body: "one & two + three"
        ))
        let string = url.absoluteString

        // An unencoded `&` ends the body at that point and an unencoded `+` arrives as a space.
        XCTAssertTrue(string.contains("%26"), string)
        XCTAssertTrue(string.contains("%2B"), string)
        XCTAssertEqual(string.hasPrefix("mailto:reports@example.com?subject="), true, string)
    }

    func testTheMailtoURLRefusesAnEmptyAddress() {
        // The caller reads nil as "fall back to the share sheet", so this is the path that stops a
        // draft opening addressed to nobody.
        XCTAssertNil(ProblemReport.mailtoURL(address: "", subject: "s", body: "b"))
    }

    func testArabicSurvivesTheRoundTripThroughTheURL() throws {
        let body = ProblemReport.body(context(arabic: "\(lam)\(shadda)\(kasra)"))
        let url = try XCTUnwrap(
            ProblemReport.mailtoURL(address: "reports@example.com", subject: "s", body: body)
        )

        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let decoded = try XCTUnwrap(
            components.queryItems?.first(where: { $0.name == "body" })?.value
        )
        XCTAssertTrue(decoded.contains("U+0651 U+0650"), "The codepoints are the payload")
    }

    // MARK: - The configured destination

    func testTheConfiguredAddressCanActuallyOpenADraft() throws {
        // Guards the one-character mistake that would break the feature silently: a typo in the
        // address still compiles, still opens a draft, and the report simply never arrives. If no
        // address is configured the share sheet is the intended path, so nil is not a failure.
        guard let address = ReportDestination.address else { return }

        XCTAssertTrue(address.contains("@"), "Not an address: \(address)")
        XCTAssertFalse(address.hasPrefix("mailto:"), "The scheme is added when the URL is built")
        XCTAssertFalse(address.contains(" "), "A space would silently truncate the recipient")

        // A real report body, Arabic and all, rather than a token string.
        let body = ProblemReport.body(context(arabic: "\(lam)\(shadda)\(kasra)"))
        let url = try XCTUnwrap(
            ProblemReport.mailtoURL(address: address, subject: "s", body: body)
        )
        XCTAssertEqual(url.scheme, "mailto")
    }

    // MARK: - Reasons

    func testEachAreaOffersOnlyReasonsThatCouldApplyToIt() {
        XCTAssertTrue(ProblemReport.Area.quranReader.reasons.contains(.diacriticsWrong))
        XCTAssertFalse(ProblemReport.Area.quranReader.reasons.contains(.athan))
        XCTAssertTrue(ProblemReport.Area.app.reasons.contains(.athan))
        XCTAssertFalse(ProblemReport.Area.app.reasons.contains(.marksCollide))
    }

    func testEveryAreaOffersAWayOutForSomethingUnanticipated() {
        // Without one, a tester who sees something not on the list has no way to say so and the
        // report is simply never sent.
        for area in [ProblemReport.Area.quranReader, .app] {
            let hasCatchAll = area.reasons.contains(.other) || area.reasons.contains(.somethingElse)
            XCTAssertTrue(hasCatchAll, "\(area.rawValue) has no catch-all reason")
        }
    }

    func testTheThreeArabicFailureModesStayDistinct() {
        // They look alike on screen and have unrelated causes — typeface, line spacing, and data or
        // shaper. Collapsing any two would throw away the only clue that separates them.
        let reasons = ProblemReport.Area.quranReader.reasons
        XCTAssertTrue(reasons.contains(.diacriticsWrong))
        XCTAssertTrue(reasons.contains(.marksCollide))
        XCTAssertTrue(reasons.contains(.textWrong))

        let raw = Set(reasons.map(\.rawValue))
        XCTAssertEqual(raw.count, reasons.count, "Two reasons share a raw value, so reports would be miscategorised")
    }
}
