import Foundation

/// Which face sets a given ayah in mushaf reading mode.
///
/// Almost always `ArabicFonts.madina`. The exception exists because of a gap measured against the
/// real text rather than guessed at: of the 70 distinct Unicode scalars the whole Uthmani edition
/// uses, `DigitalKhattNewMadina.otf` covers all but two.
///
/// | Scalar | Name | Where | Occurrences in the Quran |
/// |---|---|---|---|
/// | `U+06EA` | ARABIC EMPTY CENTRE LOW STOP | Hud 11:41 | 1 |
/// | `U+06EB` | ARABIC EMPTY CENTRE HIGH STOP | Yusuf 12:11 | 1 |
///
/// (A third, `U+FEFF`, opens Al-Fatiha 1:1 in the API payload and is already removed by
/// `QuranService.cleaned`, so it never reaches a font.)
///
/// Both are rare recitation marks, and both sit **inside a word** — `U+06EA` within مَجْرٜىٰهَا and
/// `U+06EB` within تَأْمَ۫نَّا.
///
/// **Why the whole ayah changes face, rather than just the two characters.** iOS resolves a missing
/// glyph by falling back per character, silently, to whatever font it finds. That would set one mark
/// in a different face, at a different optical size, with different anchor metrics, in the middle of
/// a DigitalKhatt word. This codebase has already been through that failure once: the original Quran
/// defect was a kasra drawn where a fatha belonged, because the system font was positioning marks
/// written for a mushaf face (`QuranFont`). Mixing faces mid-word is the same mistake with a
/// different cause, and it would be invisible to anyone who had not been told to look.
///
/// Setting the whole ayah in Amiri Quran is visible — one ayah in a different hand — but it is
/// *consistently* visible, correct within itself, and limited to two ayahs out of 6,236. A reader
/// who notices sees a different calligraphy; they do not see a misplaced mark and mistake it for the
/// text.
///
/// **Dropping the marks was never an option.** They are part of the text, they distinguish a
/// recitation, and removing them to make a font fit would be editing the Quran to suit a typeface.
///
/// The right long-term fix is upstream: two glyphs added to DigitalKhatt, after which this type
/// collapses to a single `return`. Until then `unsupportedAyahs` is deliberately a list of two and
/// not a general mechanism, so it cannot quietly grow into a habit.
public enum MushafFont {

    /// `U+06EA`, in Hud 11:41.
    public static let emptyCentreLowStop: Unicode.Scalar = "\u{06EA}"

    /// `U+06EB`, in Yusuf 12:11.
    public static let emptyCentreHighStop: Unicode.Scalar = "\u{06EB}"

    /// The scalars the mushaf face cannot set.
    public static let unsupportedScalars: Set<Unicode.Scalar> = [
        emptyCentreLowStop,
        emptyCentreHighStop
    ]

    /// The two ayahs that carry them, as `surah:ayah`.
    ///
    /// Keyed on position rather than discovered by scanning the text, for the same reason
    /// `Basmala` keys on surah number: a text test is a test of today's payload, and an edition that
    /// re-spelled something would change behaviour silently. These two are facts about the Quran,
    /// not about the API.
    public static let unsupportedAyahs: Set<AyahPosition> = [
        AyahPosition(surah: 11, ayah: 41),
        AyahPosition(surah: 12, ayah: 11)
    ]

    /// A surah/ayah pair, so the exception list reads as positions rather than as magic numbers.
    public struct AyahPosition: Hashable, Sendable {
        public let surah: Int
        public let ayah: Int

        public init(surah: Int, ayah: Int) {
            self.surah = surah
            self.ayah = ayah
        }
    }

    /// The family name to set this ayah in.
    public static func face(forSurah surah: Int, ayah: Int) -> String {
        unsupportedAyahs.contains(AyahPosition(surah: surah, ayah: ayah))
            ? ArabicFonts.uthmani
            : ArabicFonts.madina
    }

    /// Whether `text` contains a scalar the mushaf face cannot set.
    ///
    /// Not used to choose the face — `face(forSurah:ayah:)` does that from position. This exists so a
    /// test can assert the position list and the text agree, and so a future edition change shows up
    /// as a failing test rather than as a glyph quietly set in the wrong hand.
    public static func needsFallback(_ text: String) -> Bool {
        text.unicodeScalars.contains { unsupportedScalars.contains($0) }
    }
}
