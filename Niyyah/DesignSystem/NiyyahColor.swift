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

    // MARK: - Surfaces (warm neutral in light; midnight in dark)

    static let canvas = adaptive(
        light: rgb(0.965, 0.953, 0.933),   // warm paper
        dark: rgb(0.043, 0.063, 0.106)     // deep midnight
    )

    static let surface = adaptive(
        light: rgb(0.996, 0.988, 0.973),   // warm white card
        dark: rgb(0.082, 0.106, 0.157)
    )

    static let surfaceElevated = adaptive(
        light: rgb(0.933, 0.918, 0.890),
        dark: rgb(0.118, 0.149, 0.212)
    )

    static let hairline = adaptive(
        light: rgb(0, 0, 0, 0.07),
        dark: rgb(1, 1, 1, 0.09)
    )

    // MARK: - Text

    static let textPrimary = adaptive(
        light: rgb(0.106, 0.102, 0.090),
        dark: rgb(0.949, 0.933, 0.906)
    )

    static let textSecondary = adaptive(
        light: rgb(0.412, 0.392, 0.353),
        dark: rgb(0.663, 0.643, 0.596)
    )

    static let textTertiary = adaptive(
        light: rgb(0.569, 0.545, 0.502),
        dark: rgb(0.478, 0.463, 0.427)
    )

    // MARK: - Accent (deep midnight blue)

    static let accent = adaptive(
        light: rgb(0.153, 0.271, 0.443),
        dark: rgb(0.404, 0.549, 0.788)
    )

    /// A tinted fill for accent chips / selected rows (accent at low opacity, mode-aware).
    static let accentSoft = adaptive(
        light: rgb(0.153, 0.271, 0.443, 0.10),
        dark: rgb(0.404, 0.549, 0.788, 0.16)
    )

    /// Text/icon colour that sits on top of a solid `accent` fill.
    static let onAccent = Color.white

    // MARK: - Emerald (presence / completed prayers)

    static let emerald = adaptive(
        light: rgb(0.129, 0.451, 0.345),
        dark: rgb(0.353, 0.706, 0.573)
    )

    static let emeraldSoft = adaptive(
        light: rgb(0.129, 0.451, 0.345, 0.12),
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
        dark: rgb(0.075, 0.110, 0.180)
    )

    static let heroBottom = adaptive(
        light: rgb(0.965, 0.953, 0.933),
        dark: rgb(0.043, 0.063, 0.106)
    )
}
