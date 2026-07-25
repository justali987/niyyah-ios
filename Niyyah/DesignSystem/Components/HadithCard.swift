import SwiftUI

/// A small, reusable presentation of an authentic hadith: Arabic (right-to-left, regardless of app
/// language), English translation, and the exact source citation — never shown without one. Reusable
/// wherever the app cites a hadith rather than app-authored wording.
struct HadithCard: View {
    let hadith: HadithReference

    var body: some View {
        NiyyahCard {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                ArchMotif()
                    .stroke(NiyyahColor.brass.opacity(0.4), lineWidth: 1.2)
                    .frame(width: 28, height: 22)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityHidden(true)
                Text(hadith.arabic)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                Text(hadith.translation)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
                Text(hadith.citation)
                    .font(NiyyahFont.caption.italic())
                    .foregroundStyle(NiyyahColor.textTertiary)
            }
        }
    }
}

#Preview {
    HadithCard(hadith: SampleContent.hadithOfIntention)
        .padding()
        .background(NiyyahColor.canvas)
}
