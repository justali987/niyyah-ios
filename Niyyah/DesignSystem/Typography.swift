import SwiftUI

/// Semantic type styles. All are built on the system font with **relative** sizing, so Dynamic Type
/// scales everything — a core accessibility requirement. Numerals that need to stay legible and
/// non-jumpy (countdowns, times) use a rounded design with monospaced digits.
enum NiyyahFont {

    /// The big live countdown on the hero. Rounded + monospaced digits so it doesn't shimmy as it
    /// ticks, but still scales with Dynamic Type via the relative `.largeTitle` base.
    static var heroCountdown: Font {
        .system(.largeTitle, design: .rounded).weight(.semibold).monospacedDigit()
    }

    /// The next-prayer name in the hero.
    static var heroTitle: Font {
        .system(.title, design: .rounded).weight(.semibold)
    }

    static var sectionTitle: Font {
        .system(.headline).weight(.semibold)
    }

    static var cardTitle: Font {
        .system(.headline)
    }

    static var prayerName: Font {
        .system(.body, design: .rounded).weight(.medium)
    }

    /// Prayer times in the timeline — monospaced digits keep the column visually aligned.
    static var prayerTime: Font {
        .system(.body).monospacedDigit()
    }

    static var body: Font { .system(.body) }

    static var callout: Font { .system(.callout) }

    static var caption: Font { .system(.caption) }

    static var captionStrong: Font { .system(.caption).weight(.semibold) }
}
