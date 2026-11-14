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
}
