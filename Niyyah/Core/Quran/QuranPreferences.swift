import SwiftUI

/// Which Arabic orthography the reader renders.
///
/// These are two ways of writing the same revelation, not two texts — the consonantal skeleton is
/// identical and only the spelling conventions and vowel marks differ. Which one you find readable
/// depends almost entirely on which one you learned from, which is why this is a setting rather than
/// a default someone else picked.
enum QuranScript: String, CaseIterable, Codable, Sendable, Identifiable {
    /// The Madani mushaf's orthography, as printed in Saudi Arabia and across the Arab world.
    case uthmani
    /// The orthography of the mushaf printed and taught across Pakistan, India and Bangladesh.
    /// Closer to modern written Arabic spelling, and what most South Asian Muslims memorised from.
    case indopak

    var id: String { rawValue }

    /// The script a page should actually be fetched and set in.
    ///
    /// Ordinarily the one the reader chose. On a mushaf page it is always Uthmani, because
    /// `DigitalKhattNewMadina` is cut to the 1420H Madani Mushaf and that mushaf is Uthmani.
    /// Setting IndoPak in it is not a lesser result, it is a broken one, and the difference was
    /// measured over the whole Quran rather than judged by eye:
    ///
    /// | Text | Glyphs the face lacks | Places it cannot stack the waqf marks |
    /// |---|---|---|
    /// | Uthmani | 2, used twice in all (see `MushafFont`) | 0 |
    /// | IndoPak | **18, used 15,140 times** | **108** |
    ///
    /// `U+0615` accounts for 3,542 of those and `U+06E4` for 2,723. A glyph the face lacks makes
    /// iOS fall back for that one character, which ends the shaping run and splits the word on
    /// screen — reported from a device on 1 December 2026, with بِمَآ and وَبِالْاٰخِرَةِ visibly
    /// coming apart in Al-Baqara.
    ///
    /// A pure function, and deliberately not a computed property on the view, so the rule can be
    /// tested without a screen. The reader is told about the substitution in the toggle's footer:
    /// a script that changed silently would be indistinguishable from a bug.
    static func rendered(preferred: QuranScript, mushafMode: Bool) -> QuranScript {
        mushafMode ? .uthmani : preferred
    }

    var displayName: LocalizedStringKey {
        switch self {
        case .uthmani: "Uthmani"
        case .indopak: "IndoPak"
        }
    }

    var explanation: LocalizedStringKey {
        switch self {
        case .uthmani: "The Madani mushaf, as printed across the Arab world."
        case .indopak: "The mushaf printed and taught across Pakistan, India and Bangladesh."
        }
    }

    /// The Basmala as *this edition* spells it.
    ///
    /// Used in two places that must agree: the opening line the reader prints above the first ayah,
    /// and the display sheet's side-by-side comparison. Hard-coded rather than fetched so the sheet
    /// is instant and works offline — it is the one verse every reader already knows by heart, so a
    /// rendering slip would be obvious rather than subtle.
    ///
    /// This used to spell the Arabic out here, which left three spellings of the Basmala in the
    /// codebase: this one, the IndoPak edition's, and the exact prefix the Uthmani edition prepends
    /// to ayah 1. The first and third differed — a tatweel-plus-dagger alef against a bare dagger
    /// alef — so the sheet was comparing a spelling the reader never actually rendered. Deferring to
    /// `Basmala` leaves one per script.
    var basmala: String {
        switch self {
        case .uthmani: Basmala.uthmani
        case .indopak: Basmala.indopak
        }
    }

    /// What the display sheet compares. The Basmala, because everyone knows it.
    var sampleLine: String { basmala }
}

/// How the Quran reader presents itself. Reading preferences, not content preferences — nothing here
/// changes which words are shown, only their size, script and whether the translation sits beneath.
struct QuranPreferences: Codable, Equatable, Sendable {

    /// Multiplier applied to the reader's Arabic and translation text. 1.0 is the original size.
    ///
    /// A manual multiplier rather than Dynamic Type on purpose: someone reading Arabic scripture with
    /// long-sightedness wants this one screen much larger than the rest of iOS, and wants it to stay
    /// exactly where they left it. The range tops out well above the system's largest step.
    var fontScale: Double

    /// When off, the reader shows Arabic alone — the natural mode for recitation rather than study.
    var showTranslation: Bool

    var script: QuranScript

    /// Runs the ayahs together as a flowing, justified page in a mushaf face, instead of one row per
    /// ayah.
    ///
    /// Off by default, and a mode rather than a replacement. The row layout is better for study: a
    /// translation under each ayah, a play control beside it, an ayah you can tap. This one is better
    /// for recitation and for memorising, where the eye should carry on past the end of an ayah
    /// rather than stop at a row boundary. Which of those a person wants depends on why they opened
    /// the surah, so it is theirs to choose and it is remembered.
    ///
    /// Two things turn off with it, both because they cannot work in flowing text rather than because
    /// anyone wanted them gone: the translation, which has nowhere to sit, and per-ayah playback,
    /// which has no row to attach to. See `SurahReaderView`.
    var mushafMode: Bool

    static let minimumFontScale = 0.9
    static let maximumFontScale = 2.5

    init(
        fontScale: Double = 1.0,
        showTranslation: Bool = true,
        script: QuranScript = .uthmani,
        mushafMode: Bool = false
    ) {
        self.fontScale = Self.clamp(fontScale)
        self.showTranslation = showTranslation
        self.script = script
        self.mushafMode = mushafMode
    }

    /// Every field is optional on decode so settings written before this struct existed still load —
    /// the same forward-compatibility rule the rest of `PersistedSettings` follows. `fontScale` is
    /// re-clamped rather than trusted: a value from a future build with a wider range would otherwise
    /// render the surah unreadably large with no obvious way back.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fontScale = Self.clamp(try c.decodeIfPresent(Double.self, forKey: .fontScale) ?? 1.0)
        showTranslation = try c.decodeIfPresent(Bool.self, forKey: .showTranslation) ?? true
        script = try c.decodeIfPresent(QuranScript.self, forKey: .script) ?? .uthmani
        // Defaults off, so an existing reader's surah does not silently change shape on update.
        mushafMode = try c.decodeIfPresent(Bool.self, forKey: .mushafMode) ?? false
    }

    private static func clamp(_ value: Double) -> Double {
        min(maximumFontScale, max(minimumFontScale, value))
    }

    // MARK: - Resolved sizes

    /// Base point sizes are the ones the reader used before the slider existed, so a fresh install at
    /// 1.0 looks exactly as it did.
    ///
    /// Exposed as statics as well as instance properties because the options sheet previews a scale
    /// the user is still dragging, which is not yet the stored one. Two copies of "21" would drift.
    static func arabicSize(for scale: Double) -> CGFloat { 21 * scale }
    static func translationSize(for scale: Double) -> CGFloat { 15 * scale }
    static func surahTitleSize(for scale: Double) -> CGFloat { 26 * scale }

    /// Arabic diacritics stack above and below the line, so the gap between lines has to grow with
    /// the type or the marks of one line collide with the next.
    static func arabicLineSpacing(for scale: Double) -> CGFloat { 7 * scale }

    var arabicSize: CGFloat { Self.arabicSize(for: fontScale) }
    var translationSize: CGFloat { Self.translationSize(for: fontScale) }
    var surahTitleSize: CGFloat { Self.surahTitleSize(for: fontScale) }
    var arabicLineSpacing: CGFloat { Self.arabicLineSpacing(for: fontScale) }
}
