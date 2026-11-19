import CoreText
import SwiftUI
import UIKit
import XCTest
@testable import Niyyah

/// Tests that the Quran is rendered in a typeface that can position Quranic marks.
///
/// **The defect.** Reported from a device: *"instead of zair it has zabar in some places, that
/// totally changes the meaning."* The text was never wrong — the API payload was checked codepoint
/// by codepoint and every kasra is U+0650 in the right position. The reader was using
/// `Font.system`, so scripture was set in SF Arabic, a UI typeface with no rule for positioning a
/// kasra that shares a letter with a shadda. It collapsed to the default slot above the letter,
/// under the shadda, and read as a fatha. `SHADDA`+`KASRA` occurs 4 times in Al-Fatiha and 86 times
/// in Al-Kahf, which is what "in some places" meant.
///
/// **Why a test and not just the fix.** `Font.custom` given an unregistered name does not throw, does
/// not log, and does not render a fallback box. It quietly returns the system font — so the entire
/// defect comes back, looking exactly as it did, if anyone drops the font file, renames it, mistypes
/// a family name, or forgets `UIAppFonts` in `project.yml`. Four separate ways to reintroduce a
/// meaning-changing error in scripture with nothing failing anywhere. Hence loading the real font
/// out of the real bundle, by the same name the app asks for.
final class QuranFontTests: XCTestCase {

    // MARK: - The fonts are actually there

    func testEveryScriptsFontIsRegisteredAndLoadable() {
        for script in QuranScript.allCases {
            let font = UIFont(name: script.fontName, size: 21)
            XCTAssertNotNil(
                font,
                "\(script.rawValue) asks for \"\(script.fontName)\", which is not registered. "
                + "Font.custom will silently return the system font and the zair/zabar defect is back."
            )
        }
    }

    func testTheResolvedFontIsNotTheSystemFont() {
        // The assertion above passes if iOS hands back *something*. This is the one that catches a
        // silent substitution: a family that resolved to the system font would have the system
        // font's name.
        let systemFamily = UIFont.systemFont(ofSize: 21).familyName
        for script in QuranScript.allCases {
            guard let font = UIFont(name: script.fontName, size: 21) else { continue }
            XCTAssertNotEqual(
                font.familyName, systemFamily,
                "\(script.rawValue) resolved to the system font (\(systemFamily))"
            )
            XCTAssertEqual(font.familyName, script.fontName)
        }
    }

    func testTheTwoScriptsDoNotShareATypeface() {
        // IndoPak and Uthmani position marks by different conventions. Pointing both at one font
        // would reintroduce the misplacement for whichever script lost.
        XCTAssertNotEqual(QuranScript.uthmani.fontName, QuranScript.indopak.fontName)
    }

    // MARK: - The adhkar, which are the same problem in a different screen

    func testTheAdhkarFontIsRegisteredAndIsNotTheSystemFont() {
        // `AdhkarLibrary` carries 316 shadda+vowel pairs across 8,100 Arabic characters and includes
        // Quran outright: Ayat al-Kursi, Al-Ikhlas, Al-Falaq, An-Nas. DhikrCard and the widget both
        // render it, so the same misplacement applied to the same scripture outside the reader.
        let font = UIFont(name: ArabicFonts.uthmani, size: 22)
        XCTAssertNotNil(font, "\(ArabicFonts.uthmani) is not registered")
        XCTAssertNotEqual(font?.familyName, UIFont.systemFont(ofSize: 22).familyName)
    }

    func testTheReaderAndTheAdhkarAgreeOnTheUthmaniFace() {
        // Not tidiness. The app and the widget are separate binaries reading the same constant, and
        // a name that drifts between them does not fail — it falls back to the system font in one of
        // them, which is this defect reappearing in half the product.
        XCTAssertEqual(QuranScript.uthmani.fontName, ArabicFonts.uthmani)
        XCTAssertEqual(QuranScript.indopak.fontName, ArabicFonts.indopak)
    }

    // MARK: - The marks the defect was about

    // MARK: - Where the kasra sits under a shadda

    func testTheUthmaniFaceIsLeftOnItsOwnDefaults() {
        // Amiri Quran already draws a kasra under a shadda *below the letter*, which is what a
        // reader expects. Its ss05 does the opposite — it is the optional feature that tucks the
        // kasra under the shadda — so asking for any feature here would introduce on the Uthmani
        // side exactly the defect being fixed on the IndoPak side.
        XCTAssertTrue(QuranScript.uthmani.fontFeatures.isEmpty,
                      "Uthmani must stay on Amiri's defaults")
    }

    func testTheIndoPakFaceIsAskedToLowerTheKasra() {
        // Scheherazade New defaults to the kasra tucked under the shadda, above the letter, where
        // a reader of an IndoPak mushaf reads it as a zabar. cv62 is SIL's "Shadda+kasra placement".
        let features = QuranScript.indopak.fontFeatures
        XCTAssertEqual(features, [QuranFont.Feature(tag: "cv62", value: 1)])
    }

    func testEveryRequestedFeatureTagIsWellFormed() {
        // An OpenType tag is exactly four characters. A malformed one is ignored in silence, which
        // would leave the defect in place with nothing to notice.
        for script in QuranScript.allCases {
            for feature in script.fontFeatures {
                XCTAssertEqual(feature.tag.count, 4, "\(script.rawValue): bad tag \(feature.tag)")
                XCTAssertTrue(feature.tag.allSatisfy(\.isASCII), "\(script.rawValue): non-ASCII tag")
            }
        }
    }

    func testAskingForAFeatureStillResolvesTheRightTypeface() {
        // The failure this guards: a malformed descriptor silently resolves to Helvetica, which
        // would reintroduce the original defect while looking like a deliberate change of face.
        for script in QuranScript.allCases {
            let font = QuranFont.ctFont(named: script.fontName, size: 21, features: script.fontFeatures)
            let resolved = CTFontCopyFamilyName(font) as String
            XCTAssertEqual(resolved, script.fontName,
                           "\(script.rawValue) resolved to \(resolved)")
        }
    }

    // MARK: - What CoreText actually draws

    /// Shapes `text` the way `Text` would and returns the glyph names CoreText chose.
    ///
    /// This is the only honest way to test a font feature. Asking the font *whether it has* `cv62`
    /// proves nothing, because the failure being guarded against is the feature being accepted and
    /// then ignored — the descriptor is built, no error is raised, and the shaper quietly uses the
    /// default glyph. Only the shaped output distinguishes "applied" from "accepted and dropped".
    private func shapedGlyphNames(_ text: String, font: CTFont) -> [String] {
        let attributed = NSAttributedString(string: text, attributes: [.font: font])
        let line = CTLineCreateWithAttributedString(attributed)
        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { return [] }

        var names: [String] = []
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            var glyphs = [CGGlyph](repeating: 0, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)

            // The run's own font, not the one passed in: if CoreText fell back to another typeface
            // the names would otherwise be read out of the wrong font and mean nothing.
            let attrs = CTRunGetAttributes(run) as NSDictionary
            let runFont = (attrs[kCTFontAttributeName] as! CTFont)
            for glyph in glyphs {
                names.append((CTFontCopyNameForGlyph(runFont, glyph) as String?) ?? "glyph \(glyph)")
            }
        }
        return names
    }

    /// `ل` + `shadda` + `kasra` — the exact sequence from the device report, where the kasra was
    /// drawn above the letter and read as a zabar.
    private let shaddaKasra = "\u{0644}\u{0651}\u{0650}"

    func testTheIndoPakFontDrawsTheLoweredKasraUnderAShadda() {
        // The one that matters. Scheherazade New names its glyphs, and `cv62`'s alternate set for
        // `uni0650` is [`uni0650.lowered`, `uni0650`] — so value 1 selects the lowered form. If the
        // feature reaches the shaper this run contains `uni0650.lowered`; if it is accepted and
        // dropped, it contains plain `uni0650` and the device shows a zabar.
        let script = QuranScript.indopak
        let font = QuranFont.ctFont(named: script.fontName, size: 21, features: script.fontFeatures)
        let names = shapedGlyphNames(shaddaKasra, font: font)

        XCTAssertTrue(
            names.contains(where: { $0.contains("lowered") }),
            "cv62 did not reach the shaper — CoreText drew \(names). The kasra is above the letter, "
            + "which an IndoPak reader reads as a zabar."
        )
    }

    func testWithoutTheFeatureTheSameTextShapesDifferently() {
        // The control. Without it the test above could pass for the wrong reason — if the font
        // lowered the kasra by default, the assertion would succeed while proving nothing about
        // whether the feature works. This pins down that the feature is what makes the difference.
        let name = QuranScript.indopak.fontName
        let plain = shapedGlyphNames(shaddaKasra, font: QuranFont.ctFont(named: name, size: 21, features: []))
        let tuned = shapedGlyphNames(shaddaKasra, font: QuranFont.ctFont(named: name, size: 21, features: QuranScript.indopak.fontFeatures))

        XCTAssertNotEqual(
            plain, tuned,
            "the feature changed nothing in the shaped output: both ran as \(plain)"
        )
        XCTAssertFalse(
            plain.contains(where: { $0.contains("lowered") }),
            "the font already lowers the kasra by default, so cv62 is not the right lever"
        )
    }

    func testTheUthmaniFontIsAlreadyCorrectWithoutAnyFeature() {
        // Confirmed on a device: Uthmani renders correctly. This records what "correct" shapes into,
        // so that a future font update that changed it would fail here rather than on someone's
        // phone. Amiri composes the pair rather than lowering a separate mark, so the assertion is
        // only that it does *not* fall back to another typeface and does not lose a glyph.
        let script = QuranScript.uthmani
        let font = QuranFont.ctFont(named: script.fontName, size: 21, features: script.fontFeatures)
        let names = shapedGlyphNames(shaddaKasra, font: font)

        XCTAssertFalse(names.isEmpty, "nothing shaped at all")
        XCTAssertFalse(
            names.contains(where: { $0.hasPrefix("glyph ") }),
            "an unnamed glyph means CoreText fell back to another typeface: \(names)"
        )
    }

    // MARK: - What SwiftUI draws, which is not the same question

    /// Renders the sample through SwiftUI and returns the pixels.
    ///
    /// The shaping tests above prove CoreText honours `cv62`. They cannot prove the app does,
    /// because the app does not hand text to CoreText — it hands a `Font` to `Text` and SwiftUI
    /// decides what to do with it. Everything in between is private. Pixels are the only output
    /// both paths share, so pixels are what gets compared.
    @MainActor
    private func rendered(_ font: Font) -> Data? {
        let view = Text(shaddaKasra)
            .font(font)
            .foregroundStyle(.black)
            .frame(width: 160, height: 120)
            .background(.white)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.uiImage?.pngData()
    }

    @MainActor
    func testTheFeatureSurvivesIntoWhatSwiftUIDraws() {
        let name = QuranScript.indopak.fontName
        let features = QuranScript.indopak.fontFeatures

        let plain = rendered(.custom(name, fixedSize: 48))
        let shipped = rendered(QuranFont.arabic(.indopak, size: 48))
        let viaCTFont = rendered(Font(QuranFont.ctFont(named: name, size: 48, features: features)))

        XCTAssertNotNil(plain, "nothing rendered at all")
        XCTAssertNotNil(shipped, "nothing rendered at all")

        // Both data points go in the message on purpose. If this fails, the second half says
        // whether handing the CTFont straight to `Font` fares any better — which is the difference
        // between "use the other initialiser" and "SwiftUI cannot carry this at all, so the reader
        // needs a UIKit text view". One run, both answers, no device.
        XCTAssertNotEqual(
            shipped, plain,
            "SwiftUI drew identical pixels with and without cv62, so the feature was dropped "
            + "between the font and the glyphs. Font(CTFont) differed from plain: "
            + "\(viaCTFont != plain)."
        )
    }

    func testTheUthmaniFontCanDrawEveryMarkTheTextUses() {
        // Coverage is necessary but not sufficient — positioning lives in the font's GPOS table,
        // which no API here exposes. What this rules out is the cruder failure: a font that has no
        // glyph for a mark at all, where iOS falls back per-character and the marks come from a
        // different typeface than the letters.
        let marks: [(UnicodeScalar, String)] = [
            ("\u{0650}", "kasra (zair)"),
            ("\u{064E}", "fatha (zabar)"),
            ("\u{064F}", "damma"),
            ("\u{0651}", "shadda"),
            ("\u{0652}", "sukun"),
            ("\u{0670}", "superscript alef"),
            ("\u{0671}", "alef wasla"),
        ]
        guard let font = UIFont(name: QuranScript.uthmani.fontName, size: 21) else {
            return XCTFail("the Uthmani font is not registered")
        }
        // CoreText rather than the descriptor's character set, which is legitimately nil for a font
        // built with `UIFont(name:size:)` and would fail this test for the wrong reason. A glyph id
        // of 0 is CoreText's "no glyph", which is the thing being ruled out.
        let ctFont = font as CTFont
        for (scalar, name) in marks {
            var utf16 = Array(String(scalar).utf16)
            var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
            let mapped = CTFontGetGlyphsForCharacters(ctFont, &utf16, &glyphs, utf16.count)
            XCTAssertTrue(
                mapped && glyphs.allSatisfy { $0 != 0 },
                "the Uthmani font has no glyph for \(name) "
                + "(U+\(String(format: "%04X", scalar.value))) — iOS would take the marks from a "
                + "different typeface than the letters"
            )
        }
    }
}

/// Tests for the codepoints stripped out of fetched Quran text before it is shown.
final class QuranTextCleaningTests: XCTestCase {

    func testTheStrayByteOrderMarkIsRemoved() {
        // Al Quran Cloud serves this on Al-Fatiha ayah 1. Invisible, but a formatting control in
        // front of scripture, and the first thing the shaper sees.
        let served = "\u{FEFF}بِسْمِ"
        XCTAssertEqual(QuranService.cleaned(served), "بِسْمِ")
    }

    func testPrivateUseWaqfMarksAreRemoved() {
        // quran.com's IndoPak edition. On iOS these resolve to the emoji font, which put cars and
        // boats through the text of the Quran.
        let served = "بِسْمِ\u{E01A}ٱللَّهِ\u{E022}"
        XCTAssertEqual(QuranService.cleaned(served), "بِسْمِٱللَّهِ")
    }

    func testNoArabicMarkIsEverRemoved() {
        // The guard that matters most. A cleaner that reached into the Arabic block could strip a
        // vowel, which is the same class of error as misplacing one.
        let ayah = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        XCTAssertEqual(QuranService.cleaned(ayah), ayah)

        let marks: Set<UInt32> = [0x064E, 0x0650, 0x064F, 0x0651, 0x0652, 0x0670, 0x0671]
        let before = ayah.unicodeScalars.filter { marks.contains($0.value) }.count
        let after = QuranService.cleaned(ayah).unicodeScalars.filter { marks.contains($0.value) }.count
        XCTAssertEqual(before, after, "cleaning changed the number of diacritics")
        XCTAssertGreaterThan(before, 0, "the fixture should contain diacritics or it tests nothing")
    }

    func testCleaningDoesNotNormaliseOrReorderMarks() {
        // Normalisation is the tempting shortcut and the dangerous one: it reorders combining
        // marks, and the order of marks on a letter is part of how the word is read. Shadda then
        // kasra must come back as shadda then kasra.
        let shaddaThenKasra = "\u{0631}\u{0651}\u{0650}"
        let cleaned = QuranService.cleaned(shaddaThenKasra)
        XCTAssertEqual(Array(cleaned.unicodeScalars.map(\.value)), [0x0631, 0x0651, 0x0650])
    }
}
