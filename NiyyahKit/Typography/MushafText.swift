import Foundation

/// One stretch of a mushaf page that is set in a single face.
///
/// A page is a list of these, concatenated. Runs rather than a string plus ranges, deliberately:
/// range arithmetic over a joined string is where off-by-one errors live, and it is UTF-16 offsets
/// once it reaches `NSAttributedString`, which is a second place to get it wrong. A list of runs
/// cannot be misaligned — each one carries its own face — and it is testable without a font
/// installed or a view on screen.
public struct MushafRun: Equatable, Sendable {

    public enum Kind: Equatable, Sendable {
        /// The words of an ayah.
        case ayah(Int)
        /// The end-of-ayah rosette and the number inside it.
        case marker(Int)
        /// Whitespace between the two.
        case space
    }

    public let text: String
    public let face: String
    public let kind: Kind

    public init(text: String, face: String, kind: Kind) {
        self.text = text
        self.face = face
        self.kind = kind
    }
}

/// An ayah as the page builder needs it: its number and its Arabic.
public struct MushafAyah: Equatable, Sendable {
    public let ayah: Int
    public let arabic: String

    public init(ayah: Int, arabic: String) {
        self.ayah = ayah
        self.arabic = arabic
    }
}

/// Turns a surah into the runs that make up a flowing mushaf page.
///
/// **What this is for.** The ordinary reader gives each ayah its own row, which is right for study —
/// a translation beneath, a play button beside — and wrong for recitation, because the eye stops at
/// every ayah instead of carrying on. A mushaf runs the ayahs together and separates them with a
/// rosette. This builds that.
///
/// **The rosette is text, not drawing.** `U+06DD ARABIC END OF AYAH` is a `Cf` format character that
/// encloses the digits following it, and it is the one Quranic mark in these fonts with a real
/// advance width — 1279 units against Amiri Quran's 1000-unit em, where every waqf sign measures
/// zero. So the decorative circle with the number inside is produced by setting
/// `U+06DD` followed by Arabic-Indic digits, and needs no custom glyph work.
///
/// **What this deliberately does not do.** It does not break lines or justify them. Line breaking is
/// the layout engine's job and justification is the view's (`JustifiedArabicText`), and neither can
/// be decided without knowing the width — which is not a property of the text. Nor does it reproduce
/// the printed mushaf's *fixed* line breaks: that needs per-page layout data derived from the King
/// Fahd Complex print, and that data is published without any statement of copyright
/// (`docs/family-content-credits.md`). This produces a page that reads like a mushaf, not one that
/// matches a particular printing page for page.
public enum MushafText {

    /// `U+06DD`, which encloses the digits that follow it.
    public static let endOfAyah = "\u{06DD}"

    /// A number in Arabic-Indic digits, as a mushaf prints it.
    ///
    /// `U+0660`–`U+0669`, not the Extended Arabic-Indic set (`U+06F0`–`U+06F9`) used in Persian and
    /// Urdu typography. Both are in all three bundled fonts; these are the ones a Madani mushaf uses.
    public static func arabicIndicNumber(_ value: Int) -> String {
        let decimal = String(max(0, value))
        return String(decimal.compactMap { character -> Character? in
            guard
                let digit = character.wholeNumberValue,
                (0...9).contains(digit),
                let scalar = Unicode.Scalar(0x0660 + UInt32(digit))
            else { return nil }
            return Character(scalar)
        })
    }

    /// The end-of-ayah rosette carrying this ayah's number.
    public static func marker(for ayah: Int) -> String {
        endOfAyah + arabicIndicNumber(ayah)
    }

    /// The runs for one surah, in reading order.
    ///
    /// Each ayah contributes three runs — its words, a space, its marker — and ayahs are separated by
    /// a further space. The marker takes **the same face as the ayah it closes**, so that no single
    /// ayah is ever set in two faces. That matters for Hud 11:41 and Yusuf 12:11, which `MushafFont`
    /// sets in Amiri Quran because the mushaf face lacks one mark each: their rosettes come along with
    /// them rather than being left behind in a face the rest of the ayah is not using.
    public static func runs(surah: Int, ayahs: [MushafAyah]) -> [MushafRun] {
        var runs: [MushafRun] = []
        for (index, item) in ayahs.enumerated() {
            let face = MushafFont.face(forSurah: surah, ayah: item.ayah)
            runs.append(MushafRun(text: item.arabic, face: face, kind: .ayah(item.ayah)))
            runs.append(MushafRun(text: " ", face: face, kind: .space))
            runs.append(MushafRun(text: marker(for: item.ayah), face: face, kind: .marker(item.ayah)))
            if index < ayahs.count - 1 {
                runs.append(MushafRun(text: " ", face: face, kind: .space))
            }
        }
        return runs
    }

    /// The page as plain text, for accessibility and for tests.
    ///
    /// Not what gets rendered — the view needs the runs so it can set each one in its own face — but
    /// the same characters in the same order, so a test can assert that nothing was lost or added.
    public static func plainText(surah: Int, ayahs: [MushafAyah]) -> String {
        runs(surah: surah, ayahs: ayahs).map(\.text).joined()
    }
}
