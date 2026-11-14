import SwiftUI

/// A reusable presentation of one remembrance from *Ḥiṣn al-Muslim*: Arabic (always right-to-left,
/// whatever the app's language), transliteration, translation, its exact reference, and the narrated
/// virtue where the source reports one.
///
/// Mirrors `HadithCard`'s contract: religious text never appears without its source, and nothing is
/// translated by us — every field comes verbatim from the library.
struct DhikrCard: View {
    let dhikr: Dhikr
    var style: Style = .card

    enum Style {
        /// Today's single slot: the citation is clamped, because a handful of entries carry a full
        /// narration rather than a short reference and would otherwise dominate the screen.
        case card
        /// The reader, where everything is shown in full.
        case full
    }

    var body: some View {
        NiyyahCard {
            Text(dhikr.arabic)
                // Not the system font. These texts are vocalised Uthmani Arabic and several are
                // Quran outright -- Ayat al-Kursi, Al-Ikhlas, Al-Falaq, An-Nas -- with 316
                // shadda+vowel pairs across the library. SF Arabic draws the kasra in those pairs
                // above the letter, where it reads as a fatha. See NiyyahKit ArabicFonts.
                //
                // `fixedSize` to keep the previous `Font.system(size:)` semantics, so this change
                // is the typeface and nothing else.
                .font(.custom(ArabicFonts.uthmani, fixedSize: 22))
                .foregroundStyle(NiyyahColor.textPrimary)
                // `.leading`, not `.trailing`: `.environment` below wraps the frame above it, so
                // inside a right-to-left layout `.trailing` resolves to the LEFT edge and pushes the
                // Arabic there. SurahReaderView's own comment warns about exactly this.
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(6)

            Text(dhikr.transliteration)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(dhikr.translation)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let virtue = dhikr.virtue, style == .full {
                Text(virtue)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.emerald)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }

            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text(dhikr.citation)
                    .font(NiyyahFont.caption.italic())
                    .foregroundStyle(NiyyahColor.textTertiary)
                    .lineLimit(style == .card ? 2 : nil)
                    .fixedSize(horizontal: false, vertical: style == .full)

                // Only when the tradition specifies a count, so a plain dua isn't decorated with "×1".
                if dhikr.repeatCount > 1 {
                    Spacer(minLength: Spacing.xxs)
                    Text(verbatim: "×\(dhikr.repeatCount)")
                        .font(NiyyahFont.captionStrong)
                        .foregroundStyle(NiyyahColor.emerald)
                        .padding(.horizontal, Spacing.xs)
                        .padding(.vertical, 3)
                        .background(NiyyahColor.emeraldSoft, in: Capsule())
                        .fixedSize()
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Card") {
    ScrollView {
        VStack(spacing: Spacing.lg) {
            DhikrCard(dhikr: AdhkarLibrary.morning[1])
            DhikrCard(dhikr: AdhkarLibrary.morning.last!)
        }
        .padding()
    }
    .background(NiyyahColor.canvas)
}

#Preview("Full") {
    ScrollView {
        DhikrCard(dhikr: AdhkarLibrary.morning[1], style: .full)
            .padding()
    }
    .background(NiyyahColor.canvas)
}
