import Foundation

/// The Basmala, and the rule for where it belongs.
///
/// **The problem this exists to fix.** Al Quran Cloud's `quran-uthmani` edition prepends
/// *bismillāhi r-raḥmāni r-raḥīm* to the **text of ayah 1** of every surah that opens with it,
/// rather than carrying it as its own record. Nothing in the payload marks where it ends. Rendered
/// verbatim, Al-Kahf 1 reads
///
/// > بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ٱلْحَمْدُ لِلَّهِ ٱلَّذِىٓ أَنزَلَ عَلَىٰ عَبْدِهِ ٱلْكِتَٰبَ وَلَمْ يَجْعَل لَّهُۥ عِوَجَا
///
/// — which is not ayah 1 of Al-Kahf in any mushaf, and is not what the Saheeh International
/// translation sitting beside it says either. Someone reciting from the screen would recite the
/// Basmala as part of the ayah. For a Quran reader that is a content error, not a formatting one.
///
/// **Why the rule is keyed on the surah and never on the text.** The prepended string is
/// byte-identical to Al-Fatiha's ayah 1, where the Basmala genuinely *is* the first ayah. So
/// "does this text start with the Basmala?" cannot answer "should it be removed?" — in Al-Fatiha the
/// answer is no and the text is the same. Three cases, decided by surah number alone:
///
/// | Surah | The Basmala is | What to do |
/// |---|---|---|
/// | 1, Al-Fatiha | ayah 1 itself | leave the text alone, show no separate line |
/// | 9, At-Tawbah | absent entirely | leave the text alone, show no separate line |
/// | all others | an opening, not an ayah | strip it from ayah 1, show it as its own line |
///
/// **The two scripts disagreed, which is how this surfaced.** quran.com's IndoPak edition does *not*
/// prepend it — Al-Kahf 1 arrives there as `اَلۡحَمۡدُ لِلّٰهِ…`. So before this type the reader showed
/// the Basmala in Uthmani and omitted it in IndoPak, for the same ayah of the same surah. Stripping
/// the Uthmani prefix makes the ayah text agree across both, and `opensSurah` then supplies the
/// opening line for both rather than for neither.
public enum Basmala {

    /// The exact scalar sequence Al Quran Cloud prepends.
    ///
    /// Written as escapes rather than as Arabic, deliberately. The Basmala has several spellings that
    /// look identical on screen and compare unequal: this one uses **alef wasla** (`U+0671`) in
    /// the name of Allah and in *ar-raḥmān*, and a **dagger alef** (`U+0670`) rather than a
    /// tatweel-plus-dagger. `QuranScript.sampleLine` used to spell the same words a third way for the
    /// font preview, and that spelling would not have matched here; it now defers to this constant,
    /// so the sheet compares what the reader actually renders. An editor, a copy-paste through a
    /// normalizing field, or a well-meant "fix" to the Arabic would silently break the comparison and
    /// quietly put the Basmala back inside ayah 1 — escapes make the bytes reviewable and hard to
    /// damage by accident.
    ///
    /// Matched with `hasPrefix`, which compares by canonical equivalence rather than by raw scalars.
    /// That is deliberate and slightly more forgiving than it looks: a payload that ordered shadda
    /// before fatha, or vice versa, still matches, because the two orderings are canonically
    /// equivalent. `BasmalaTests` pins the scalars themselves so the constant cannot drift
    /// unnoticed.
    public static let uthmani: String =
        "\u{0628}\u{0650}\u{0633}\u{0652}\u{0645}\u{0650}\u{0020}"       // بِسْمِ
        + "\u{0671}\u{0644}\u{0644}\u{0651}\u{064E}\u{0647}\u{0650}\u{0020}" // ٱللَّهِ
        + "\u{0671}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}\u{0652}"
        + "\u{0645}\u{064E}\u{0670}\u{0646}\u{0650}\u{0020}"             // ٱلرَّحْمَٰنِ
        + "\u{0671}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}\u{0650}"
        + "\u{064A}\u{0645}\u{0650}"                                      // ٱلرَّحِيمِ

    /// The same words in IndoPak orthography, as quran.com's IndoPak edition spells them.
    ///
    /// Not a transliteration of the above but a genuinely different spelling, which is the whole
    /// reason the script toggle exists: plain alef (`U+0627`) where Uthmani has alef wasla,
    /// `U+06E1` (small high dotless head of khah) where Uthmani has sukun, and the name of Allah
    /// written without the shadda. Rendering the Uthmani scalars in the IndoPak face would
    /// display, and would quietly show a reader who chose IndoPak the spelling they did not.
    ///
    /// Taken from the edition itself (`/quran/verses/indopak?chapter_number=1`, where the Basmala
    /// is ayah 1), so the opening line matches the ayahs printed beneath it.
    public static let indopak: String =
        "\u{0628}\u{0650}\u{0633}\u{06E1}\u{0645}\u{0650}\u{0020}"        // bismi
        + "\u{0627}\u{0644}\u{0644}\u{0647}\u{0650}\u{0020}"               // Allahi
        + "\u{0627}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}\u{06E1}"
        + "\u{0645}\u{0670}\u{0646}\u{0650}\u{0020}"                       // ar-Rahmani
        + "\u{0627}\u{0644}\u{0631}\u{0651}\u{064E}\u{062D}\u{0650}"
        + "\u{064A}\u{06E1}\u{0645}\u{0650}"                                // ar-Raheemi

    /// Al-Fatiha, where the Basmala is counted as the first ayah.
    public static func isFirstAyah(ofSurah surah: Int) -> Bool { surah == 1 }

    /// At-Tawbah, the one surah that does not open with it.
    public static func isAbsent(fromSurah surah: Int) -> Bool { surah == 9 }

    /// Whether this surah should show the Basmala as its own line above the ayahs.
    ///
    /// False for Al-Fatiha because it is already there as ayah 1 — printing it twice would be worse
    /// than the bug being fixed. False for At-Tawbah because it is not part of that surah.
    public static func opensSurah(_ surah: Int) -> Bool {
        !isFirstAyah(ofSurah: surah) && !isAbsent(fromSurah: surah)
    }

    /// An ayah's own text, with the prepended Basmala removed where it was never part of the ayah.
    ///
    /// Returns `text` unchanged for every ayah but the first, for Al-Fatiha and At-Tawbah, and for
    /// any text that does not actually begin with `uthmani` — the IndoPak lines take that last path,
    /// so this is safe to apply to either script without asking which one it is.
    ///
    /// **If the edition ever re-spells its Basmala** the prefix stops matching and this returns the
    /// text untouched, so the Basmala reappears inside ayah 1. That is the old bug returning, which
    /// is visible on the first surah anyone opens — rather than this guessing at a boundary and
    /// truncating the start of a real ayah, which would not be.
    public static func stripped(from text: String, surah: Int, ayah: Int) -> String {
        guard ayah == 1, opensSurah(surah), text.hasPrefix(uthmani) else { return text }
        let remainder = text.dropFirst(uthmani.count)
        // The edition separates the Basmala from the ayah with a single space, which goes with it.
        return String(remainder.drop { $0.isWhitespace })
    }
}
