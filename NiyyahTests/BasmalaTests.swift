import XCTest
@testable import Niyyah

/// Tests for where the Basmala belongs.
///
/// The defect these guard was found on a device: Al-Kahf's ayah 1 read
/// *bismillāhi r-raḥmāni r-raḥīm al-ḥamdu lillāhi…* as one ayah, because Al Quran Cloud's
/// `quran-uthmani` edition prepends the Basmala to the text of ayah 1 instead of carrying it
/// separately, and nothing in the payload says where it ends. In a Quran reader that is a content
/// error — someone reciting from the screen recites the Basmala as part of the ayah, and the
/// translation printed beside it does not contain it.
///
/// **The fixtures are escape sequences, not Arabic.** Deliberately. The whole mechanism turns on an
/// exact scalar match, and several spellings of the Basmala look identical on screen while comparing
/// unequal. An Arabic literal in a test file is one normalizing paste away from passing against the
/// wrong bytes, which would leave the test green and the reader broken.
final class BasmalaTests: XCTestCase {

    /// Al-Ikhlas 112:1 exactly as the edition serves it: Basmala, a space, then the ayah.
    ///
    /// A real payload rather than one built from `Basmala.uthmani`, so that these tests fail if the
    /// constant itself drifts. Constructing the input from the constant would make the comparison
    /// circular and would pass no matter what the constant said.
    private let ikhlasAsServed =
        "\u{0628}\u{0650}\u{0633}\u{0652}\u{0645}\u{0650}\u{0020}"
        + "\u{0671}\u{0644}\u{0644}\u{0651}\u{064E}\u{0647}\u{0650}"
        + "\u{0020}\u{0671}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}"
        + "\u{0652}\u{0645}\u{064E}\u{0670}\u{0646}\u{0650}\u{0020}"
        + "\u{0671}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}\u{0650}"
        + "\u{064A}\u{0645}\u{0650}\u{0020}\u{0642}\u{064F}\u{0644}"
        + "\u{0652}\u{0020}\u{0647}\u{064F}\u{0648}\u{064E}\u{0020}"
        + "\u{0671}\u{0644}\u{0644}\u{0651}\u{064E}\u{0647}\u{064F}"
        + "\u{0020}\u{0623}\u{064E}\u{062D}\u{064E}\u{062F}\u{064C}"

    /// What ayah 1 of Al-Ikhlas actually is: *qul huwa llāhu aḥad*.
    private let ikhlasAyahOnly =
        "\u{0642}\u{064F}\u{0644}\u{0652}\u{0020}\u{0647}\u{064F}"
        + "\u{0648}\u{064E}\u{0020}\u{0671}\u{0644}\u{0644}\u{0651}"
        + "\u{064E}\u{0647}\u{064F}\u{0020}\u{0623}\u{064E}\u{062D}"
        + "\u{064E}\u{062F}\u{064C}"

    /// The IndoPak edition does not prepend anything, so its lines must pass through untouched.
    private let kahfIndoPak =
        "\u{0627}\u{064E}\u{0644}\u{06E1}\u{062D}\u{064E}\u{0645}"
        + "\u{06E1}\u{062F}\u{064F}"

    // MARK: - The constants are the editions' own bytes

    /// Pins the scalar sequence. If someone retypes the Arabic, or an editor normalizes it, the
    /// prefix stops matching what the API sends and the Basmala silently returns to ayah 1 — so this
    /// has to assert on codepoints rather than on how it looks.
    func testTheUthmaniSpellingIsTheEditionsOwn() {
        let expected: [UInt32] = [
            0x0628, 0x0650, 0x0633, 0x0652, 0x0645, 0x0650, 0x0020,
            0x0671, 0x0644, 0x0644, 0x0651, 0x064E, 0x0647, 0x0650, 0x0020,
            0x0671, 0x0644, 0x0631, 0x0651, 0x064E, 0x062D, 0x0652,
            0x0645, 0x064E, 0x0670, 0x0646, 0x0650, 0x0020,
            0x0671, 0x0644, 0x0631, 0x0651, 0x064E, 0x062D, 0x0650,
            0x064A, 0x0645, 0x0650
        ]
        XCTAssertEqual(
            Basmala.uthmani.unicodeScalars.map(\.value), expected,
            "the Uthmani Basmala no longer matches the prefix api.alquran.cloud prepends to ayah 1"
        )
    }

    func testTheIndoPakSpellingIsTheEditionsOwn() {
        let expected: [UInt32] = [
            0x0628, 0x0650, 0x0633, 0x06E1, 0x0645, 0x0650, 0x0020,
            0x0627, 0x0644, 0x0644, 0x0647, 0x0650, 0x0020,
            0x0627, 0x0644, 0x0631, 0x0651, 0x064E, 0x062D, 0x06E1,
            0x0645, 0x0670, 0x0646, 0x0650, 0x0020,
            0x0627, 0x0644, 0x0631, 0x0651, 0x064E, 0x062D, 0x0650,
            0x064A, 0x06E1, 0x0645, 0x0650
        ]
        XCTAssertEqual(
            Basmala.indopak.unicodeScalars.map(\.value), expected,
            "the IndoPak Basmala no longer matches quran.com's IndoPak edition"
        )
    }

    /// The reason there are two constants at all. If these ever become equal, one script is being
    /// shown the other's orthography and the script toggle is not doing what it says.
    func testTheTwoScriptsSpellItDifferently() {
        XCTAssertNotEqual(Basmala.uthmani, Basmala.indopak)
        XCTAssertEqual(QuranScript.uthmani.basmala, Basmala.uthmani)
        XCTAssertEqual(QuranScript.indopak.basmala, Basmala.indopak)
    }

    /// The display sheet compares what the reader renders. These were separate spellings once, which
    /// meant the sheet showed a Basmala no surah ever displayed.
    func testTheComparisonSheetShowsWhatTheReaderRenders() {
        for script in QuranScript.allCases {
            XCTAssertEqual(script.sampleLine, script.basmala, "\(script.rawValue) compares the wrong spelling")
        }
    }

    // MARK: - Stripping

    func testTheBasmalaIsRemovedFromTheFirstAyahOfAnOrdinarySurah() {
        XCTAssertEqual(
            Basmala.stripped(from: ikhlasAsServed, surah: 112, ayah: 1),
            ikhlasAyahOnly,
            "ayah 1 of Al-Ikhlas should be qul huwa llahu ahad and nothing before it"
        )
    }

    /// The separating space goes with the Basmala. Left behind it would indent the first word of
    /// every surah by one space, which in a centred right-to-left line is visible.
    func testTheSeparatingSpaceGoesWithIt() {
        let result = Basmala.stripped(from: ikhlasAsServed, surah: 112, ayah: 1)
        XCTAssertFalse(result.hasPrefix(" "), "a leading space was left behind")
        // `result.first` is a `Character` — a whole grapheme cluster — so for قُ it is the qaf
        // *and its damma*, which no single scalar equals. Asking for the first scalar is what this
        // assertion always meant. (The same confusion of levels is what made `WaqfMarks.joined`
        // silently do nothing; see the note there.)
        XCTAssertEqual(result.unicodeScalars.first, "\u{0642}", "should begin at the qaf of qul")
    }

    /// **Al-Fatiha is the case that makes this rule surah-based rather than text-based.** The string
    /// the edition prepends elsewhere is byte-identical to Al-Fatiha's genuine first ayah, so
    /// "starts with the Basmala" cannot decide whether to remove it.
    func testAlFatihasFirstAyahIsLeftAlone() {
        XCTAssertEqual(
            Basmala.stripped(from: Basmala.uthmani, surah: 1, ayah: 1),
            Basmala.uthmani,
            "the Basmala is ayah 1 of Al-Fatiha — removing it would delete an ayah"
        )
        XCTAssertFalse(Basmala.opensSurah(1), "Al-Fatiha must not print it twice")
    }

    /// At-Tawbah is the one surah that does not open with the Basmala. Nothing to strip, and nothing
    /// to print — printing it would add words to the Quran.
    func testAtTawbahNeitherStripsNorPrintsIt() {
        let bara = "\u{0628}\u{064E}\u{0631}\u{064E}\u{0622}\u{0621}\u{064E}\u{0629}\u{064C}"
        XCTAssertEqual(Basmala.stripped(from: bara, surah: 9, ayah: 1), bara)
        XCTAssertFalse(Basmala.opensSurah(9), "At-Tawbah does not open with the Basmala")
    }

    /// Only ayah 1 carries the prefix. Guarding the rest matters because an ayah could legitimately
    /// begin with these words — and truncating a real ayah is a worse failure than the original bug.
    func testNoLaterAyahIsEverTouched() {
        for ayah in 2...10 {
            XCTAssertEqual(
                Basmala.stripped(from: ikhlasAsServed, surah: 112, ayah: ayah),
                ikhlasAsServed,
                "ayah \(ayah) was modified"
            )
        }
    }

    /// The IndoPak lines go through the same call, because the service should not have to ask which
    /// script it is holding. They do not carry the prefix, so nothing happens to them.
    func testIndoPakTextPassesThroughUnchanged() {
        XCTAssertEqual(Basmala.stripped(from: kahfIndoPak, surah: 18, ayah: 1), kahfIndoPak)
    }

    func testTextThatDoesNotCarryThePrefixIsUntouched() {
        XCTAssertEqual(Basmala.stripped(from: "", surah: 18, ayah: 1), "")
        XCTAssertEqual(Basmala.stripped(from: ikhlasAyahOnly, surah: 112, ayah: 1), ikhlasAyahOnly)
    }

    /// Caching means a value can pass through more than once. A second pass must not eat the start of
    /// the ayah.
    func testStrippingTwiceIsTheSameAsStrippingOnce() {
        let once = Basmala.stripped(from: ikhlasAsServed, surah: 112, ayah: 1)
        let twice = Basmala.stripped(from: once, surah: 112, ayah: 1)
        XCTAssertEqual(once, twice)
    }

    // MARK: - Which surahs print an opening line

    func testEverySurahExceptAlFatihaAndAtTawbahOpensWithIt() {
        for surah in 1...114 {
            let expected = surah != 1 && surah != 9
            XCTAssertEqual(
                Basmala.opensSurah(surah), expected,
                "surah \(surah) should \(expected ? "" : "not ")print the Basmala above its ayahs"
            )
        }
    }

    func testTheTwoSpecialCasesAreNamedRatherThanMerelyExcluded() {
        XCTAssertTrue(Basmala.isFirstAyah(ofSurah: 1))
        XCTAssertFalse(Basmala.isFirstAyah(ofSurah: 2))
        XCTAssertTrue(Basmala.isAbsent(fromSurah: 9))
        XCTAssertFalse(Basmala.isAbsent(fromSurah: 8))
    }
}
