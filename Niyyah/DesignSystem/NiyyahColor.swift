import SwiftUI

/// Niyyah's colour system. One restrained palette: a warm neutral canvas, a deep midnight-blue
/// accent, and an emerald reserved for "done / present" moments. Amber and a soft terracotta carry
/// warnings and misses — the terracotta is deliberately gentle, never an alarming red, because the
/// product never shames a missed prayer.
///
/// Every token adapts to light and dark. Authored as a namespaced enum (`NiyyahColor.canvas`) rather
/// than free-floating `Color` extensions so the whole palette is discoverable in one place.
enum NiyyahColor {

    /// Builds a light/dark-adaptive colour from two `UIColor`s.
    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in traits.userInterfaceStyle == .dark ? dark : light })
    }

    private static func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: a)
    }

    /// Builds a colour from 0–255 channel values, matching how the design handoff specifies them.
    private static func hex(_ r: Int, _ g: Int, _ b: Int, _ a: Double = 1) -> UIColor {
        UIColor(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, alpha: a)
    }

    /// The handoff's ink colour, `#12151a` — several of its tokens are this at a set opacity rather
    /// than distinct colours, so they're derived from it here too.
    private static let ink = (r: 18, g: 21, b: 26)
    private static func inkAlpha(_ alpha: Double) -> UIColor { hex(ink.r, ink.g, ink.b, alpha) }

    // MARK: - Surfaces
    //
    // Light values are the exact tokens from the Today/Qibla design handoff, which is light-only.
    //
    // Dark is now designed too, rather than the originals left standing in for it: direction
    // "Pre-dawn", chosen from three explored on a canvas. A deeper, bluer ground with cool blue-white
    // text, where before a warm cream sat on a blue-black ground — two temperatures arguing, which is
    // what made the theme read as unfinished no matter how carefully anything was placed. The accent
    // is lifted to carry on the deeper ground, and tertiary text was raised to clear 4.5:1, which the
    // old warm grey did not.
    //
    // Dark matters here: Niyyah is opened before Fajr and after Isha more than at any other hour.

    static let canvas = adaptive(
        light: hex(242, 239, 233),         // #f2efe9 — handoff "Ground"
        dark: rgb(0.055, 0.071, 0.125)     // #0e1220 — "Pre-dawn" ground
    )

    static let surface = adaptive(
        light: hex(253, 252, 250),         // #fdfcfa — handoff "Surface"
        dark: rgb(0.090, 0.110, 0.180)     // #171c2e
    )

    static let surfaceElevated = adaptive(
        light: hex(236, 238, 243),         // #eceef3 — handoff "Navy tint (subtle)"
        dark: rgb(0.125, 0.149, 0.235)     // #20263c
    )

    static let hairline = adaptive(
        light: inkAlpha(0.07),             // handoff "Divider"
        dark: rgb(0.910, 0.922, 0.961, 0.10)
    )

    // MARK: - Text

    static let textPrimary = adaptive(
        light: hex(ink.r, ink.g, ink.b),   // #12151a
        dark: rgb(0.910, 0.922, 0.961)     // #e8ebf5
    )

    static let textSecondary = adaptive(
        light: inkAlpha(0.5),
        dark: rgb(0.600, 0.612, 0.663)     // #999ca9 — 6.5:1 on ground
    )

    static let textTertiary = adaptive(
        light: inkAlpha(0.45),
        dark: rgb(0.502, 0.514, 0.557)     // #80838e — 4.6:1, was ~4.1:1
    )

    // MARK: - Accent (deep midnight blue)

    static let accent = adaptive(
        light: hex(36, 69, 122),           // #24457a — handoff "Navy"
        dark: rgb(0.498, 0.659, 0.910)     // #7fa8e8
    )

    /// A tinted fill for accent chips / selected rows (accent at low opacity, mode-aware).
    static let accentSoft = adaptive(
        light: hex(221, 227, 239),         // #dde3ef — handoff "Navy tint"
        dark: rgb(0.498, 0.659, 0.910, 0.16)
    )

    /// The faint stroke used for the decorative eight-point star behind the countdown dial.
    static let starOutline = adaptive(
        light: hex(213, 218, 228),         // #d5dae4
        dark: rgb(0.498, 0.659, 0.910, 0.30)
    )

    /// Text/icon colour that sits on top of a solid `accent` fill.
    static let onAccent = Color.white

    // MARK: - Emerald (presence / completed prayers)

    static let emerald = adaptive(
        light: hex(46, 125, 91),           // #2e7d5b — handoff "Sage"
        dark: rgb(0.353, 0.706, 0.573)
    )

    static let emeraldSoft = adaptive(
        light: hex(227, 237, 231),         // #e3ede7 — handoff "Sage tint"
        dark: rgb(0.353, 0.706, 0.573, 0.16)
    )

    // MARK: - States (gentle by design)

    /// Calibration / accuracy warnings on the Qibla screen.
    static let warning = adaptive(
        light: rgb(0.792, 0.514, 0.106),
        dark: rgb(0.925, 0.678, 0.286)
    )

    /// "Late" / "missed" accents — a warm terracotta, never a harsh alarm red.
    static let attention = adaptive(
        light: rgb(0.741, 0.376, 0.290),
        dark: rgb(0.886, 0.529, 0.435)
    )

    /// A quiet brass used *sparingly* for Ramadan touches only. Not gold-plating.
    static let brass = adaptive(
        light: rgb(0.647, 0.514, 0.290),
        dark: rgb(0.804, 0.678, 0.463)
    )

    // MARK: - Hero (a calm, restrained two-stop wash — not a noisy gradient)

    static let heroTop = adaptive(
        light: rgb(0.925, 0.933, 0.949),
        dark: rgb(0.086, 0.118, 0.208)
    )

    static let heroBottom = adaptive(
        light: rgb(0.965, 0.953, 0.933),
        dark: rgb(0.055, 0.071, 0.125)
    )
}
