import XCTest
@testable import Niyyah

/// Tests for attaching standalone waqf marks to the word before them.
///
/// The property that matters most is the one the whole change rests on: **only whitespace moves.**
/// Every test that touches real text here compares the scalar sequences with all spaces removed, so
/// a change that dropped, added, reordered or respelled any letter, vowel or pause sign fails
/// loudly rather than shipping as a typographic tweak to the Quran.
///
/// Escapes rather than Arabic literals throughout, for the reason `BasmalaTests` gives: a literal is
/// one normalising paste away from testing the wrong bytes while still looking right.
final class WaqfMarksTests: XCTestCase {

    /// Three short words of real Arabic, enough to have word boundaries to move.
    private let alif = "\u{0628}\u{0650}\u{0633}\u{0652}\u{0645}\u{0650}"      // bismi
    private let baa = "\u{0642}\u{064F}\u{0644}\u{0652}"                        // qul
    private let jeem = "\u{0647}\u{064F}\u{0648}\u{064E}"                       // huwa

    private let threeDots = "\u{06DB}"   // ARABIC SMALL HIGH THREE DOTS, zero width
    private let jeemMark = "\u{06DA}"    // ARABIC SMALL HIGH JEEM, zero width
    private let rubElHizb = "\u{06DE}"   // START OF RUB EL HIZB, a 652-unit spacing glyph
    private let sajdah = "\u{06E9}"      // PLACE OF SAJDAH, a 671-unit spacing glyph

    /// Every scalar except spaces, in order. If two texts agree on this, they differ only in
    /// whitespace.
    private func withoutSpaces(_ text: String) -> [UInt32] {
        text.unicodeScalars.map(\.value).filter { $0 != 0x20 }
    }

    // MARK: - Which marks are in scope

    /// Pins the range. Widening it by one would reach `U+06DD`, the end-of-ayah rosette — which has a
    /// real advance, renders correctly on its own, and is the character `MushafText` inserts
    /// deliberately. This function would then eat the rosettes.
    func testTheRangeIsTheSevenZeroWidthPauseSigns() {
        XCTAssertEqual(WaqfMarks.pauseSigns.lowerBound, 0x06D6)
        XCTAssertEqual(WaqfMarks.pauseSigns.upperBound, 0x06DC)
        XCTAssertEqual(WaqfMarks.pauseSigns.count, 7)
    }

    /// The three markers that measured as **spacing** glyphs must stay out of scope. They are drawn
    /// to stand between words; attaching them to a word would be a new defect, not a fix.
    func testTheSpacingMarkersAreNotTreatedAsPauseSigns() {
        for scalar in ["\u{06DD}", "\u{06DE}", "\u{06E9}"] {
            let value = scalar.unicodeScalars.first!
            XCTAssertFalse(
                WaqfMarks.isPauseSign(value),
                "U+\(String(value.value, radix: 16, uppercase: true)) has a real advance width and "
                + "renders correctly standalone; joining it would push a symbol onto a word"
            )
        }
    }

    func testTheSevenPauseSignsAreAllRecognised() {
        for value in 0x06D6...0x06DC {
            XCTAssertTrue(WaqfMarks.isPauseSign(Unicode.Scalar(UInt32(value))!))
        }
        XCTAssertFalse(WaqfMarks.isPauseSign("\u{0650}"))  // kasra
        XCTAssertFalse(WaqfMarks.isPauseSign("\u{0020}"))  // space
    }

    func testIsStandaloneMarkOnlyMatchesTokensThatAreNothingElse() {
        XCTAssertTrue(WaqfMarks.isStandaloneMark(threeDots))
        XCTAssertTrue(WaqfMarks.isStandaloneMark(threeDots + jeemMark))
        XCTAssertFalse(WaqfMarks.isStandaloneMark(""))
        XCTAssertFalse(WaqfMarks.isStandaloneMark(baa))
        XCTAssertFalse(WaqfMarks.isStandaloneMark(baa + threeDots), "already attached")
        XCTAssertFalse(WaqfMarks.isStandaloneMark(rubElHizb))
    }

    // MARK: - Joining

    /// The shape Al-Baqara 2:2 actually arrives in: a word, a space, a lone mark, a space, a word.
    func testAStandaloneMarkAttachesToTheWordBeforeIt() {
        let before = "\(alif) \(threeDots) \(baa)"
        let after = WaqfMarks.joined(before)
        XCTAssertEqual(after, "\(alif)\(threeDots) \(baa)")
        XCTAssertEqual(after.split(separator: " ").count, 2, "three tokens became two")
    }

    func testEveryStandaloneMarkInALongerAyahIsJoined() {
        let before = "\(alif) \(baa) \(threeDots) \(jeem) \(jeemMark) \(baa)"
        let after = WaqfMarks.joined(before)
        XCTAssertEqual(after, "\(alif) \(baa)\(threeDots) \(jeem)\(jeemMark) \(baa)")
        for token in after.split(separator: " ") {
            XCTAssertFalse(WaqfMarks.isStandaloneMark(token), "a mark was left without a base")
        }
    }

    /// Al-Kahf 1 ends with a lone `U+06DC`, so a trailing mark is a real case and not a contrivance.
    func testATrailingMarkJoinsTheLastWord() {
        let before = "\(alif) \(baa) \u{06DC}"
        XCTAssertEqual(WaqfMarks.joined(before), "\(alif) \(baa)\u{06DC}")
    }

    /// Pins the trap that made the first version of `joined` do nothing at all.
    ///
    /// A combining mark attaches to whatever precedes it, a space included, so at `Character`
    /// level a space followed by `U+06DB` is **one** grapheme cluster and a standalone mark cannot
    /// exist. `split(separator: " ")` therefore never saw the mark as its own token and returned
    /// the ayah untouched — for every ayah, silently, from 30 November to 2 December 2026.
    ///
    /// The first assertion is the Unicode fact, so that if a future Swift changes grapheme
    /// breaking this test says so rather than the feature quietly breaking again. The second is
    /// the consequence: the implementation must work in scalars.
    func testASpaceFollowedByAMarkIsOneCharacterButTwoScalars() {
        let spaced = " " + threeDots
        XCTAssertEqual(spaced.count, 1, "a space plus a combining mark is one grapheme cluster")
        XCTAssertEqual(spaced.unicodeScalars.count, 2, "but two scalars, which is the level to work at")

        // The whole point: splitting this by Character finds no lone mark.
        let ayah = "\(alif) \(threeDots) \(baa)"
        XCTAssertFalse(
            ayah.split(separator: " ").contains { WaqfMarks.isStandaloneMark($0) },
            "if this ever becomes true, Character-level splitting would work and this note is stale"
        )
        // And joining still has to happen anyway.
        XCTAssertEqual(WaqfMarks.joined(ayah), "\(alif)\(threeDots) \(baa)")
    }

    // MARK: - Nothing but whitespace changes

    /// The central test. Strip the spaces from both sides and the scalars must be identical.
    func testOnlyWhitespaceEverChanges() {
        let cases = [
            "\(alif) \(threeDots) \(baa)",
            "\(alif) \(baa) \(threeDots) \(jeem) \(jeemMark) \(baa)",
            "\(alif) \(baa) \u{06DC}",
            "\(alif) \(rubElHizb) \(baa)",
            "\(alif) \(sajdah) \(baa)",
            "\(baa)\(threeDots) \(jeem)",
            baa,
            ""
        ]
        for text in cases {
            XCTAssertEqual(
                withoutSpaces(WaqfMarks.joined(text)), withoutSpaces(text),
                "joining altered something other than whitespace"
            )
        }
    }

    /// Caching means a value can pass through more than once; a second pass must be a no-op.
    func testJoiningTwiceIsTheSameAsJoiningOnce() {
        let once = WaqfMarks.joined("\(alif) \(threeDots) \(baa) \(jeemMark) \(jeem)")
        XCTAssertEqual(WaqfMarks.joined(once), once)
    }

    // MARK: - What must be left alone

    func testSpacingMarkersKeepTheirOwnSpaceAndTheirOwnToken() {
        for marker in [rubElHizb, sajdah] {
            let before = "\(alif) \(marker) \(baa)"
            XCTAssertEqual(
                WaqfMarks.joined(before), before,
                "a spacing marker was attached to a word, which is a new defect rather than a fix"
            )
        }
    }

    /// `U+06DC` appears attached to a word twice in the Quran as well as standalone five times. The
    /// attached ones must pass through untouched.
    func testAMarkAlreadyAttachedIsUntouched() {
        let before = "\(alif)\u{06DC} \(baa)"
        XCTAssertEqual(WaqfMarks.joined(before), before)
    }

    func testTextWithNoMarksIsReturnedUnchanged() {
        let before = "\(alif) \(baa) \(jeem)"
        XCTAssertEqual(WaqfMarks.joined(before), before)
        XCTAssertEqual(WaqfMarks.joined(""), "")
    }

    /// A mark with nothing before it cannot be attached to anything. It stays as its own token rather
    /// than being deleted — tidying an edge case is not a reason to remove a character from the
    /// Quran. Not a shape the editions currently send, but reachable after `Basmala.stripped`.
    func testAMarkWithNoPrecedingWordIsLeftAlone() {
        let before = "\(threeDots) \(baa)"
        XCTAssertEqual(WaqfMarks.joined(before), before)
        XCTAssertEqual(withoutSpaces(WaqfMarks.joined(before)), withoutSpaces(before))
    }

    // MARK: - Interaction with the mushaf page

    /// `MushafText` inserts `U+06DD` plus Arabic-Indic digits as the end-of-ayah rosette. If the
    /// range above ever widened to include `U+06DD`, this function would start swallowing them.
    func testTheEndOfAyahRosettesSurviveJoining() {
        let page = MushafText.plainText(surah: 112, ayahs: [
            MushafAyah(ayah: 1, arabic: "\(alif) \(threeDots) \(baa)"),
            MushafAyah(ayah: 2, arabic: jeem)
        ])
        let joined = WaqfMarks.joined(page)

        XCTAssertEqual(withoutSpaces(joined), withoutSpaces(page))
        XCTAssertTrue(joined.contains(MushafText.marker(for: 1)))
        XCTAssertTrue(joined.contains(MushafText.marker(for: 2)))
        XCTAssertEqual(
            joined.unicodeScalars.filter { $0.value == 0x06DD }.count, 2,
            "a rosette was eaten"
        )
    }
}
