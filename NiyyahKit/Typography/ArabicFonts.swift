import Foundation

/// The family names of the bundled Arabic typefaces.
///
/// Plain strings in NiyyahKit rather than `Font` values, for two reasons. NiyyahKit carries no
/// SwiftUI and should not start; and the app and the widget are separate binaries that both render
/// the same vocalised Arabic, so the one thing they must agree on is the name. A name that drifts
/// between the two does not fail — it falls back to the system font in one of them, which is the
/// defect these fonts were added to fix, reappearing in half the product.
///
/// Why bundled fonts at all, in short: SF Arabic has no positioning rule for a kasra that shares a
/// letter with a shadda, so it draws the kasra above the letter where it reads as a fatha — a
/// change of meaning in scripture. The long version, with counts, is in `Niyyah/Core/Quran/
/// QuranFont.swift` and `docs/family-content-credits.md`.
public enum ArabicFonts {

    /// Amiri Quran — the Quranic cut of Amiri, drawn for Uthmani orthography.
    ///
    /// Used for the Quran reader's Uthmani script and for the adhkar, which are Uthmani and include
    /// actual Quran: Ayat al-Kursi, Al-Ikhlas, Al-Falaq and An-Nas.
    public static let uthmani = "Amiri Quran"

    /// Scheherazade New — SIL's wide-coverage Naskh, used for the reader's IndoPak script.
    ///
    /// Chosen for its rights and its mark positioning, not for authenticity: it is not a South Asian
    /// mushaf face and a reader who learned from one will notice.
    public static let indopak = "Scheherazade New"

    /// DigitalKhatt New Madina — the face for mushaf reading mode.
    ///
    /// Amine Anane's Metafont-derived variable font, cut to match the 1420H Madani Mushaf, licensed
    /// SIL OFL 1.1 (© Amine Anane; © Tarteel Inc.). Chosen over the King Fahd Complex page fonts for
    /// one reason above all others: **its rights are stated and theirs are not.** The QPC page fonts
    /// would give exact print fidelity, but every source for them — the Quranic Universal Library,
    /// the official KFGQPC mirror, the community archives — either says nothing about copyright or
    /// says so in those words ("We don't have copyright information for this resource"). That is the
    /// position the athan audio was in before the commission was signed, and it was not shipped from
    /// there either.
    ///
    /// The trade is size and justification. 2.5 MB against Amiri Quran's 134 KB, because this font
    /// carries a mushaf's calligraphy rather than a letterform set — still a fiftieth of the 56–199
    /// MB the 604 page fonts would cost. And DigitalKhatt's real trick, stretching letters to justify
    /// a line the way a calligrapher does, lives in a HarfBuzz fork that CoreText cannot run, so the
    /// first pass justifies by whitespace and will read looser than print.
    ///
    /// **Two marks in the whole Quran are missing from it**, each used exactly once, and both inside
    /// a word: `U+06EA` (empty centre low stop) in Hud 11:41, and `U+06EB` (empty centre high stop)
    /// in Yusuf 12:11. Amiri Quran has both. See `MushafFont` for how those two ayahs are handled and
    /// why per-character fallback was not the answer.
    public static let madina = "DigitalKhatt New Madina"
}
