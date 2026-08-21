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

    /// The Basmala in this script, shown in the display sheet so the two can be compared side by side
    /// before committing to one. Hard-coded rather than fetched so the sheet is instant and works
    /// offline — it is the one verse every reader already knows by heart, so a rendering slip would
    /// be obvious rather than subtle.
    var sampleLine: String {
        switch self {
        case .uthmani: "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ"
        case .indopak: "بِسۡمِ اللهِ الرَّحۡمٰنِ الرَّحِيۡمِ"
        }
    }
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

    static let minimumFontScale = 0.9
    static let maximumFontScale = 2.5

    init(fontScale: Double = 1.0, showTranslation: Bool = true, script: QuranScript = .uthmani) {
        self.fontScale = Self.clamp(fontScale)
        self.showTranslation = showTranslation
        self.script = script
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
