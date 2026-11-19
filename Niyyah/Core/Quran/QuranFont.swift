import CoreText
import SwiftUI
import UIKit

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
    /// and nothing else. `UIFont(descriptor:size:)` on the tuned path is a fixed size too, so both
    /// branches behave the same under Dynamic Type.
    ///
    /// **Built through `UIFont` rather than handing the `CTFont` straight to `Font`.**
    ///
    /// The feature itself was proven to work: shaped through CoreText, `cv62` selects
    /// `uni0650.lowered` exactly as intended, and a test asserts it. Yet the device still drew the
    /// kasra above the letter. So the setting was being lost somewhere between the font and the
    /// glyphs, and `Font(_: CTFont)` is the only step in between.
    ///
    /// `UIFont(descriptor:size:)` carries the descriptor's feature settings, and `Font(_: UIFont)`
    /// wraps that font rather than re-resolving it by name. `QuranFontTests` renders the text both
    /// ways and compares the pixels, because that is the only thing that can tell whether SwiftUI
    /// kept the feature or quietly dropped it.
    ///
    /// The descriptor is built from UIKit types rather than by bridging the `CTFontDescriptor`
    /// across. `CTFontDescriptorRef` is declared bridged to `id`, not specifically to
    /// `UIFontDescriptor`, so `as UIFontDescriptor` is a downcast the compiler may well reject —
    /// and this change is going to a device build without a CI run in front of it. Two UIKit
    /// constants and a dictionary cannot fail that way. `.featureSettings` is the same underlying
    /// key as `kCTFontFeatureSettingsAttribute`, so the settings array is unchanged.
    static func arabic(_ script: QuranScript, size: CGFloat) -> Font {
        let features = script.fontFeatures
        guard !features.isEmpty else { return .custom(script.fontName, fixedSize: size) }
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: script.fontName,
            .featureSettings: featureSettings(features)
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }

    /// The feature settings array, in the shape both CoreText and UIKit read it in.
    nonisolated static func featureSettings(_ features: [Feature]) -> [[String: Any]] {
        features.map { feature in
            [
                kCTFontOpenTypeFeatureTag as String: feature.tag,
                kCTFontOpenTypeFeatureValue as String: feature.value
            ]
        }
    }

    /// One OpenType feature setting: a four-character tag and the value selecting one of its
    /// alternatives.
    struct Feature: Equatable, Sendable {
        let tag: String
        let value: Int
    }

    /// The same font, asked to use a non-default alternative.
    ///
    /// Built through CoreText rather than `UIFontDescriptor`, whose feature-key names have been
    /// renamed across SDK versions; `kCTFontOpenTypeFeatureTag` has not. Bridged through
    /// `[String: Any]` rather than `[CFString: Any]` for the same reason — fewer ways to fail on a
    /// machine this code cannot be compiled on.
    ///
    /// **A tag the font does not have is ignored in silence.** That is the desirable failure here:
    /// if a value is wrong the text renders exactly as it does today, rather than breaking.
    nonisolated static func ctFont(named name: String, size: CGFloat, features: [Feature]) -> CTFont {
        let base = CTFontCreateWithName(name as CFString, size, nil)
        let settings = featureSettings(features)
        let descriptor = CTFontDescriptorCreateCopyWithAttributes(
            CTFontCopyFontDescriptor(base),
            [kCTFontFeatureSettingsAttribute as String: settings] as CFDictionary
        )
        return CTFontCreateWithFontDescriptor(descriptor, size, nil)
    }
}

extension QuranScript {

    /// OpenType features this script's typeface needs switched away from its default.
    ///
    /// **Reported from a device, 19 November 2026, after the typefaces had already shipped:**
    /// *"الدِّينِ this is still wrong — it should be zair not zabar."* Correct, and the earlier fix
    /// was only half of one. Bundling a Quranic typeface stopped the kasra being *lost*; it did not
    /// settle *which of two legitimate positions* the kasra is drawn in.
    ///
    /// Where a kasra sits under a shadda is a convention, not a rule, and the two mushaf traditions
    /// disagree. The Madani convention tucks the kasra beneath the shadda — above the letter. The
    /// South Asian convention puts it below the letter, where a zair always goes. Both are correct
    /// typography; only one is correct *for the reader*, and a kasra drawn above the letter is read
    /// as a zabar by someone who learned from an IndoPak mushaf. Which is the original complaint,
    /// unchanged, arriving a second time because the first fix answered a different question.
    ///
    /// The two fonts happen to default opposite ways:
    ///
    /// | Script | Typeface | Default kasra-under-shadda | Needs |
    /// |---|---|---|---|
    /// | Uthmani | Amiri Quran | below the letter — already right | nothing |
    /// | IndoPak | Scheherazade New | tucked under the shadda — reads as a zabar | `cv62` |
    ///
    /// Amiri is deliberately left alone. Its `ss05` does the *opposite* of what is wanted here —
    /// it is the optional feature that moves the kasra under the shadda — so enabling it would
    /// introduce on the Uthmani side the very defect being fixed on the IndoPak side.
    ///
    /// `cv62` is SIL's "Shadda+kasra placement" for U+064D and U+0650 when combined with U+0651.
    /// Documented settings are 0 default, 1 lowered, 2 raised. **Unverified on a device**: one
    /// published source numbers these differently, and a feature value that is wrong is ignored in
    /// silence, leaving today's rendering. So the risk of being wrong is no change, not a worse one.
    var fontFeatures: [QuranFont.Feature] {
        switch self {
        case .uthmani: []
        case .indopak: [QuranFont.Feature(tag: "cv62", value: 1)]
        }
    }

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
