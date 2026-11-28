import XCTest
@testable import Niyyah

/// Tests for the flowing mushaf page.
///
/// The property these exist to protect is that **mushaf mode changes the arrangement of the Quran
/// and never its content.** Everything else here is typography and can be argued about; losing or
/// duplicating a word cannot. So the central test takes real ayah text, builds a page, and asserts
/// the Arabic comes back out of it unchanged.
final class MushafTextTests: XCTestCase {

    /// Al-Ikhlas 112:1 — *qul huwa llāhu aḥad*. Escapes rather than Arabic, for the reason given in
    /// `BasmalaTests`: a literal is one normalising paste away from testing the wrong bytes.
    private let ikhlas1 =
        "\u{0642}\u{064F}\u{0644}\u{0652}\u{0020}\u{0647}\u{064F}"
        + "\u{0648}\u{064E}\u{0020}\u{0671}\u{0644}\u{0644}\u{0651}"
        + "\u{064E}\u{0647}\u{064F}\u{0020}\u{0623}\u{064E}\u{062D}"
        + "\u{064E}\u{062F}\u{064C}"

    private let ikhlas2 =
        "\u{0671}\u{0644}\u{0644}\u{0651}\u{064E}\u{0647}\u{064F}\u{0020}"
        + "\u{0671}\u{0644}\u{0635}\u{0651}\u{064E}\u{0645}\u{064E}\u{062F}\u{064F}"

    // MARK: - The numbers

    func testTheRosetteNumbersAreArabicIndicDigits() {
        XCTAssertEqual(MushafText.arabicIndicNumber(1), "\u{0661}")
        XCTAssertEqual(MushafText.arabicIndicNumber(7), "\u{0667}")
        XCTAssertEqual(MushafText.arabicIndicNumber(10), "\u{0661}\u{0660}")
        XCTAssertEqual(MushafText.arabicIndicNumber(286), "\u{0662}\u{0668}\u{0666}")
        XCTAssertEqual(MushafText.arabicIndicNumber(0), "\u{0660}")
    }

    /// Not the Extended Arabic-Indic set. Both ranges exist in all three bundled fonts, so getting
    /// this wrong would render perfectly and print Persian/Urdu numerals in a Madani mushaf.
    func testTheDigitsAreNotTheExtendedArabicIndicSet() {
        for value in [1, 5, 9, 123] {
            for scalar in MushafText.arabicIndicNumber(value).unicodeScalars {
                XCTAssertTrue(
                    (0x0660...0x0669).contains(scalar.value),
                    "U+\(String(scalar.value, radix: 16, uppercase: true)) is outside the "
                    + "Arabic-Indic range; U+06F0-U+06F9 is the Persian/Urdu set and is wrong here"
                )
            }
        }
    }

    /// `U+06DD` is a prefixed format character: it encloses the digits that **follow** it. Reversed,
    /// the number would sit outside the rosette.
    func testTheRosetteComesBeforeItsDigits() {
        let marker = MushafText.marker(for: 3)
        XCTAssertEqual(marker.unicodeScalars.first?.value, 0x06DD)
        XCTAssertEqual(marker, "\u{06DD}\u{0663}")
    }

    // MARK: - Nothing is lost

    /// The test that matters. Every scalar of every ayah must survive into the page, in order.
    func testEveryAyahsTextSurvivesIntoThePageUnchanged() {
        let ayahs = [
            MushafAyah(ayah: 1, arabic: ikhlas1),
            MushafAyah(ayah: 2, arabic: ikhlas2)
        ]
        let page = MushafText.plainText(surah: 112, ayahs: ayahs)

        // Strip what the builder adds — the rosettes and their digits — and the Arabic must be
        // exactly the ayahs, joined by single spaces.
        let withoutMarkers = page.unicodeScalars.filter { scalar in
            scalar.value != 0x06DD && !(0x0660...0x0669).contains(scalar.value)
        }
        let rebuilt = String(String.UnicodeScalarView(withoutMarkers))
            .split(separator: " ", omittingEmptySubsequences: true)
            .joined(separator: " ")
        let expected = (ikhlas1 + " " + ikhlas2)
            .split(separator: " ", omittingEmptySubsequences: true)
            .joined(separator: " ")

        XCTAssertEqual(rebuilt, expected, "mushaf mode altered the text of the Quran")
    }

    func testEachAyahContributesItsWordsASpaceAndAMarker() {
        let runs = MushafText.runs(surah: 112, ayahs: [MushafAyah(ayah: 1, arabic: ikhlas1)])
        XCTAssertEqual(runs.count, 3)
        XCTAssertEqual(runs[0].kind, .ayah(1))
        XCTAssertEqual(runs[0].text, ikhlas1)
        XCTAssertEqual(runs[1].kind, .space)
        XCTAssertEqual(runs[2].kind, .marker(1))
    }

    func testAyahsAreSeparatedButThePageDoesNotEndWithASpace() {
        let runs = MushafText.runs(surah: 112, ayahs: [
            MushafAyah(ayah: 1, arabic: ikhlas1),
            MushafAyah(ayah: 2, arabic: ikhlas2)
        ])
        XCTAssertEqual(runs.count, 7, "three runs per ayah plus one separator")
        XCTAssertEqual(runs.last?.kind, .marker(2))
        XCTAssertNotEqual(runs.last?.kind, .space)
    }

    func testAnEmptySurahProducesNoRuns() {
        XCTAssertTrue(MushafText.runs(surah: 112, ayahs: []).isEmpty)
        XCTAssertEqual(MushafText.plainText(surah: 112, ayahs: []), "")
    }

    // MARK: - Faces

    func testEveryRunOfAnOrdinarySurahUsesTheMushafFace() {
        let runs = MushafText.runs(surah: 112, ayahs: [
            MushafAyah(ayah: 1, arabic: ikhlas1),
            MushafAyah(ayah: 2, arabic: ikhlas2)
        ])
        for run in runs {
            XCTAssertEqual(run.face, ArabicFonts.madina)
        }
    }

    /// Hud 11:41 carries `U+06EA`, which the mushaf face cannot set, so that ayah falls back — and
    /// its rosette must come with it, or the ayah would be set in two faces.
    func testTheFallbackAyahAndItsRosetteShareOneFace() {
        let runs = MushafText.runs(surah: 11, ayahs: [
            MushafAyah(ayah: 40, arabic: ikhlas1),
            MushafAyah(ayah: 41, arabic: ikhlas1),
            MushafAyah(ayah: 42, arabic: ikhlas1)
        ])
        let faces = Dictionary(grouping: runs) { run -> Int in
            switch run.kind {
            case .ayah(let n), .marker(let n): return n
            case .space: return -1
            }
        }
        XCTAssertEqual(Set(faces[41]?.map(\.face) ?? []), [ArabicFonts.uthmani],
                       "Hud 11:41 and its rosette must both be Amiri Quran")
        XCTAssertEqual(Set(faces[40]?.map(\.face) ?? []), [ArabicFonts.madina])
        XCTAssertEqual(Set(faces[42]?.map(\.face) ?? []), [ArabicFonts.madina])
    }

    /// No run may mix faces within itself, which is the whole point of splitting into runs.
    func testNoRunIsEmptyAndEveryRunHasAFace() {
        let runs = MushafText.runs(surah: 2, ayahs: (1...10).map {
            MushafAyah(ayah: $0, arabic: ikhlas1)
        })
        for run in runs {
            XCTAssertFalse(run.text.isEmpty, "an empty run would be a bug in the builder")
            XCTAssertFalse(run.face.isEmpty)
        }
    }
}
