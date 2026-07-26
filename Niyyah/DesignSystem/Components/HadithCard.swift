import SwiftUI

/// A small, reusable presentation of an authentic hadith: Arabic (right-to-left, regardless of app
/// language), English translation, and the exact source citation — never shown without one. Reusable
/// wherever the app cites a hadith rather than app-authored wording.
struct HadithCard: View {
    let hadith: HadithReference

    var body: some View {
        PhotoHeaderCard(photoAssetName: hadith.photoAssetName) {
            Text(hadith.arabic)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(NiyyahColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
            Text(hadith.translation)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(hadith.citation)
                .font(NiyyahFont.caption.italic())
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    HadithCard(hadith: HadithLibrary.intention)
        .padding()
        .background(NiyyahColor.canvas)
}
