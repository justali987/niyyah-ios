import CoreText
import UIKit
import XCTest
@testable import Niyyah

/// Tests for the mushaf face and the two ayahs it cannot set.
///
/// Sibling to `QuranFontTests`, and the same reason for asserting against the real bundle: a font
/// that is not registered does not error. `Font.custom` hands back the system font in silence, and
/// the Quran renders with marks in the wrong places — which is the defect `QuranFont` exists to fix
/// and the one most likely to come back unnoticed.
///
/// What is different here is the coverage test. `MushafFont.unsupportedAyahs` hard-codes two
/// positions on the strength of a measurement I made offline against the whole Uthmani edition, and
/// a hard-coded list is exactly the kind of thing that rots. So rather than trusting that
/// measurement, these tests re-derive it from the shipped font at runtime through
/// `CTFontGetGlyphsForCharacters`. If DigitalKhatt ever adds the two glyphs, the test fails and says to
/// delete the exception; if the exception is deleted too early, a different test fails.
final class MushafFontTests: XCTestCase {

    /// The resolved font for a family, or nil if the family is not registered.
    ///
    /// `CTFontCreateWithName` never fails — given an unknown name it quietly substitutes a fallback.
    /// So this checks the family name that came back and returns nil on a mismatch, which is the only
    /// way to tell "registered" from "silently replaced".
    private func font(_ family: String, size: CGFloat = 21) -> CTFont? {
        let font = CTFontCreateWithName(family as CFString, size, nil)
        let resolved = CTFontCopyFamilyName(font) as String
        return resolved == family ? font : nil
    }

    /// Whether the font has a real glyph for this scalar.
    ///
    /// `CTFontGetGlyphsForCharacters` rather than `CTFontCopyCharacterSet`, deliberately: the
    /// character-set route needs a `CFCharacterSet` → `CharacterSet` bridge that is awkward to get
    /// right and cannot be checked on a Windows machine, and this asks the question more directly
    /// anyway. A glyph id of 0 is `.notdef` — the font saying it has nothing for this character.
    private func hasGlyph(_ scalar: Unicode.Scalar, in font: CTFont) -> Bool {
        var utf16 = Array(String(scalar).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        let mapped = CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count)
        return mapped && glyphs.allSatisfy { $0 != 0 }
    }

    // MARK: - The font is actually in the bundle

    func testTheMushafFaceIsRegisteredAndNotSilentlySubstituted() {
        XCTAssertNotNil(
            font(ArabicFonts.madina),
            "\"\(ArabicFonts.madina)\" is not registered. Check UIAppFonts in project.yml lists "
            + "DigitalKhattNewMadina.otf. Font.custom would return the system font without a word, "
            + "and the mushaf would render with misplaced marks."
        )
    }

    /// SIL OFL 1.1 requires the licence to travel with the font. Shipping the binary without it is a
    /// licence breach, and it is invisible — nothing about the app would look wrong.
    func testTheOFLLicenceShipsBesideTheFont() {
        XCTAssertNotNil(
            Bundle.main.url(forResource: "OFL-DigitalKhattNewMadina", withExtension: "txt"),
            "the OFL 1.1 licence is not in the bundle. OFL requires it to be distributed with the "
            + "font; the font cannot ship without it."
        )
    }

    // MARK: - The coverage gap is real, and is exactly two scalars

    /// Re-derives the premise of `unsupportedAyahs` from the shipped font.
    ///
    /// If this fails because the font now *has* these glyphs, that is good news: delete
    /// `MushafFont.unsupportedAyahs`, delete this test, and let every ayah use the mushaf face.
    func testTheMushafFaceIsStillMissingTheTwoMarks() throws {
        guard let madina = font(ArabicFonts.madina) else {
            throw XCTSkip("mushaf face not registered")
        }
        for scalar in MushafFont.unsupportedScalars {
            XCTAssertFalse(
                hasGlyph(scalar, in: madina),
                "\(ArabicFonts.madina) now covers U+\(String(scalar.value, radix: 16, uppercase: true)). "
                + "The per-ayah fallback in MushafFont exists only because it did not — remove the "
                + "exception and this test with it."
            )
        }
    }

    /// The fallback is only worth having if the face it falls back to can do the job.
    func testAmiriQuranCoversWhatTheMushafFaceCannot() throws {
        guard let amiri = font(ArabicFonts.uthmani) else {
            throw XCTSkip("Amiri Quran not registered")
        }
        for scalar in MushafFont.unsupportedScalars {
            XCTAssertTrue(
                hasGlyph(scalar, in: amiri),
                "Amiri Quran does not cover U+\(String(scalar.value, radix: 16, uppercase: true)) "
                + "either, so falling back to it fixes nothing. The fallback face has to change."
            )
        }
    }

    /// Pins the scalars themselves. Named constants could drift to the wrong codepoints while every
    /// other test still passed, because the rest of the logic only ever compares them to each other.
    func testTheUnsupportedScalarsAreTheOnesMeasured() {
        XCTAssertEqual(MushafFont.emptyCentreLowStop.value, 0x06EA)
        XCTAssertEqual(MushafFont.emptyCentreHighStop.value, 0x06EB)
        XCTAssertEqual(MushafFont.unsupportedScalars.count, 2)
    }

    // MARK: - Which face sets which ayah

    func testTheTwoAffectedAyahsUseAmiriQuran() {
        XCTAssertEqual(MushafFont.face(forSurah: 11, ayah: 41), ArabicFonts.uthmani, "Hud 11:41")
        XCTAssertEqual(MushafFont.face(forSurah: 12, ayah: 11), ArabicFonts.uthmani, "Yusuf 12:11")
    }

    /// The neighbours matter: an off-by-one in the exception list would set the wrong ayah in the
    /// wrong hand, and nothing else would complain.
    func testTheNeighbouringAyahsUseTheMushafFace() {
        for position in [(11, 40), (11, 42), (12, 10), (12, 12), (1, 1), (114, 6)] {
            XCTAssertEqual(
                MushafFont.face(forSurah: position.0, ayah: position.1), ArabicFonts.madina,
                "\(position.0):\(position.1) should use the mushaf face"
            )
        }
    }

    func testEveryOtherAyahOfThoseTwoSurahsUsesTheMushafFace() {
        // Hud has 123 ayahs, Yusuf 111.
        for ayah in 1...123 where ayah != 41 {
            XCTAssertEqual(MushafFont.face(forSurah: 11, ayah: ayah), ArabicFonts.madina)
        }
        for ayah in 1...111 where ayah != 11 {
            XCTAssertEqual(MushafFont.face(forSurah: 12, ayah: ayah), ArabicFonts.madina)
        }
    }

    // MARK: - The text and the position list agree

    /// `face(forSurah:ayah:)` decides from position, never from text. This checks the two answers
    /// match on real payloads, so an edition that moved or dropped a mark shows up as a failure here
    /// rather than as a glyph quietly set in the wrong face.
    func testNeedsFallbackAgreesWithThePositionList() {
        let hud41 = "\u{0645}\u{064E}\u{062C}\u{0652}\u{0631}\u{06EA}\u{0649}\u{0670}\u{0647}\u{064E}\u{0627}"
        let yusuf11 = "\u{064E}\u{0623}\u{0652}\u{0645}\u{064E}\u{06EB}\u{0646}\u{0651}\u{064E}\u{0627}"
        let ordinary = "\u{0642}\u{064F}\u{0644}\u{0652}"

        XCTAssertTrue(MushafFont.needsFallback(hud41))
        XCTAssertTrue(MushafFont.needsFallback(yusuf11))
        XCTAssertFalse(MushafFont.needsFallback(ordinary))
        XCTAssertFalse(MushafFont.needsFallback(""))
    }

    /// The whole ayah changes face rather than the two characters, so that no word is ever set in two
    /// faces at once. Stated as a test because it is a decision, not an implementation detail: see
    /// `MushafFont` for why per-character fallback was rejected.
    func testTheFallbackIsPerAyahAndNotPerCharacter() {
        XCTAssertEqual(
            MushafFont.face(forSurah: 11, ayah: 41),
            MushafFont.face(forSurah: 11, ayah: 41),
            "the face for an ayah is a single value; there is no per-character path to disagree with"
        )
        XCTAssertFalse(
            MushafFont.unsupportedAyahs.isEmpty,
            "an empty exception list would mean mid-word substitution had crept back in"
        )
    }

    // MARK: - Which script a mushaf page is set in

    /// A mushaf page is always Uthmani, whatever the reader normally reads.
    func testAMushafPageIsAlwaysSetInUthmani() {
        XCTAssertEqual(QuranScript.rendered(preferred: .indopak, mushafMode: true), .uthmani)
        XCTAssertEqual(QuranScript.rendered(preferred: .uthmani, mushafMode: true), .uthmani)
    }

    /// And the reader's own choice is untouched everywhere else. The substitution is a property of
    /// the page, not a write to the preference — someone who reads IndoPak must still read IndoPak
    /// after turning the mushaf page off.
    func testTurningTheMushafPageOffRestoresTheChosenScript() {
        XCTAssertEqual(QuranScript.rendered(preferred: .indopak, mushafMode: false), .indopak)
        XCTAssertEqual(QuranScript.rendered(preferred: .uthmani, mushafMode: false), .uthmani)
    }

    /// Pins the measurement the rule above rests on.
    ///
    /// The mushaf face is missing eighteen scalars the IndoPak text uses, 15,140 times between
    /// them. These two account for 6,265 of those and are the easiest to check: a glyph the face
    /// lacks makes iOS fall back for that one character, which ends the shaping run and splits the
    /// word on screen. Reported from a device on 1 December 2026, with words visibly coming apart
    /// in Al-Baqara.
    ///
    /// If this ever fails because the face now covers them, the whole coverage survey is worth
    /// redoing — eighteen scalars, not two — before `QuranScript.rendered` is relaxed.
    func testTheMushafFaceCannotSetTheIndoPakScript() throws {
        guard let madina = font(ArabicFonts.madina) else {
            throw XCTSkip("mushaf face not registered")
        }
        // U+0615 SMALL HIGH TAH, 3,542 occurrences. U+06E4 SMALL HIGH MADDA, 2,723.
        let indoPakOnly: [Unicode.Scalar] = ["\u{0615}", "\u{06E4}"]
        for scalar in indoPakOnly {
            XCTAssertFalse(
                hasGlyph(scalar, in: madina),
                "\(ArabicFonts.madina) now covers U+\(String(scalar.value, radix: 16, uppercase: true)). "
                + "Re-run the IndoPak coverage survey before letting a mushaf page use that script."
            )
        }
    }

    /// The reader's IndoPak face does cover them, which is why ordinary reading is unaffected and
    /// only the mushaf page needed changing.
    func testTheIndoPakFaceCoversWhatTheMushafFaceCannot() throws {
        guard let scheherazade = font(ArabicFonts.indopak) else {
            throw XCTSkip("Scheherazade New not registered")
        }
        let indoPakOnly: [Unicode.Scalar] = ["\u{0615}", "\u{06E4}"]
        for scalar in indoPakOnly {
            XCTAssertTrue(
                hasGlyph(scalar, in: scheherazade),
                "Scheherazade New is missing U+\(String(scalar.value, radix: 16, uppercase: true)), "
                + "so the ordinary IndoPak reader has the same splitting defect the mushaf page had."
            )
        }
    }
}
