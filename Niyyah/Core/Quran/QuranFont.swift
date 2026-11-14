import SwiftUI

/// The bundled typefaces the Quran is rendered in, and the reason they are bundled at all.
///
/// **The defect this exists for.** The reader used `Font.system`, so Quranic text was set in SF
/// Arabic — Apple's UI typeface. Reported from a device: *"instead of zair it has zabar in some
/// places, that totally changes the meaning."* The text was never wrong. Checked against the API
/// payload codepoint by codepoint, every kasra is U+0650 and every fatha U+064E, correctly placed.
/// What was wrong was where the glyphs were drawn.
///
/// Uthmani orthography stacks marks. `SHADDA` followed by `KASRA` occurs 4 times in Al-Fatiha and 86
/// times in Al-Kahf, and the kasra belongs *below the letter* while the shadda sits above it. A
/// typeface without Quranic mark positioning has no rule for that pair and collapses the kasra to
/// the default above-the-letter slot, under the shadda — which is read as a fatha. Hence "in some
/// places": precisely the places a shadda appears. `SUPERSCRIPT ALEF` (U+0670), 168 times in Al-Kahf
/// alone, fails the same way.
///
/// A vowel is not decoration in Arabic. It is the grammar, so a misplaced one is not a cosmetic
/// problem but a change of meaning in scripture, which is the most serious class of defect this app
/// can have.
///
/// **Why these two.** Both are SIL Open Font License 1.1, so they can be redistributed inside a
/// commercial app without asking anyone — the same standard of rights clearance A1 and A2 were held
/// to. Both were verified before being committed: `GPOS`, `GSUB` and `GDEF` present (GPOS is the
/// table that carries mark positioning; without it nothing here is fixed) and all 18 Quranic marks
/// in the cmap.
enum QuranFont {

    /// The one way Quranic text should be asked for.
    ///
    /// `fixedSize` rather than `size` deliberately. `Font.custom(_:size:)` scales with Dynamic Type
    /// on top of whatever is passed, and the reader already has its own pinch-to-zoom scale. Two
    /// multipliers on the same text would make the pinch gesture behave differently per device.
    /// `fixedSize` keeps the previous `Font.system(size:)` semantics so this change is the typeface
    /// and nothing else.
    static func arabic(_ script: QuranScript, size: CGFloat) -> Font {
        .custom(script.fontName, fixedSize: size)
    }
}

extension QuranScript {

    /// The font this orthography must be rendered in.
    ///
    /// Not interchangeable. IndoPak spelling uses marks and letter forms that a Uthmani mushaf font
    /// positions by different rules, so rendering one script in the other's typeface reintroduces
    /// the misplacement this whole file exists to fix.
    ///
    /// Returned as the family name, which is what `Font.custom` matches and what `UIAppFonts` in
    /// `project.yml` registers. **A name that is not registered falls back to the system font in
    /// silence** — no error, no log, nothing to notice — which is the original bug returning
    /// invisibly. `QuranFontTests` loads each of these out of the real bundle for that reason.
    var fontName: String {
        switch self {
        case .uthmani:
            // Amiri Quran: the Quranic cut of Amiri, drawn for exactly this text. Named in
            // NiyyahKit because the widget renders the same vocalised Arabic from its own binary.
            ArabicFonts.uthmani
        case .indopak:
            // Scheherazade New, SIL's wide-coverage Naskh. Chosen for its rights and its mark
            // positioning rather than for authenticity: it is not a South Asian mushaf face, and
            // a reader who learned from one will notice. It is a correct rendering of the text in
            // the wrong hand, where the system font was an incorrect rendering — so this is an
            // improvement and not the finish. A true IndoPak face needs licence clearance first.
            //
            // Note also that this script's waqf marks are still dropped upstream, in
            // `QuranService.cleaned`, for reasons given there.
            ArabicFonts.indopak
        }
    }
}
