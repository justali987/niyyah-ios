import SwiftUI

/// A card with a curated photo background and a bottom gradient scrim so text stays legible — the
/// "lively" alternative to `NiyyahCard`'s flat surface, used sparingly for mood-driven content
/// (Ramadan's daily card) rather than everywhere. Photos are loose bundled JPEGs (not an asset
/// catalog), sourced under the Unsplash License (free for commercial use, no attribution required —
/// each one individually verified before adding; see `Resources/Photos/`), loaded the same way the
/// bundled audio files already are (`Bundle.main.url(forResource:withExtension:)`), since SwiftUI's
/// `Image(_:)` only resolves asset-catalog entries, not loose bundle resources.
struct PhotoBackedCard<Content: View>: View {
    let photoAssetName: String
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            photo
                .resizable()
                .aspectRatio(contentMode: .fill)

            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .center,
                endPoint: .bottom
            )

            content
                .padding(Spacing.md)
        }
        .frame(height: 190)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .strokeBorder(NiyyahColor.hairline, lineWidth: 1)
        )
    }

    @ViewBuilder
    private var photo: some View {
        if let url = Bundle.main.url(forResource: photoAssetName, withExtension: "jpg"),
           let uiImage = UIImage(contentsOfFile: url.path) {
            Image(uiImage: uiImage)
        } else {
            // Missing/renamed asset — a flat fallback rather than a crash or a blank card.
            Rectangle().fill(NiyyahColor.surfaceElevated)
        }
    }
}

#Preview {
    PhotoBackedCard(photoAssetName: "ramadan_softer_pace") {
        VStack(alignment: .leading, spacing: 4) {
            Text("A softer pace").font(NiyyahFont.cardTitle).foregroundStyle(.white)
            Text("Fasting slows the day.").font(NiyyahFont.callout).foregroundStyle(.white.opacity(0.9))
        }
    }
    .padding()
    .background(NiyyahColor.canvas)
}
