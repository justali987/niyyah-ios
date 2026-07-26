import SwiftUI

/// A card with a photo strip across the top and content below on the normal card surface.
///
/// Deliberately different from `PhotoBackedCard` (which lays text *over* a full-bleed photo): that
/// works for a title plus one short line, but not for a hadith's Arabic + translation + citation,
/// where text-over-photo gets hard to read no matter how heavy the scrim. Photo on top, text below
/// keeps the liveliness without trading away legibility — and it's the same split the reference apps
/// use for their longer dua/hadith cards.
///
/// Photos are loose bundled JPEGs loaded via `Bundle.main.url(forResource:withExtension:)` — see
/// `PhotoBackedCard` for why that rather than an asset catalog. A nil/missing asset simply drops the
/// photo strip and renders as a plain card, so content never disappears.
struct PhotoHeaderCard<Content: View>: View {
    let photoAssetName: String?
    var photoHeight: CGFloat = 116
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let image = loadedImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: photoHeight)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .overlay(alignment: .bottom) {
                        // A short fade into the card surface so the photo doesn't end on a hard line.
                        LinearGradient(
                            colors: [.clear, NiyyahColor.surface],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 28)
                    }
            }

            VStack(alignment: .leading, spacing: Spacing.sm) {
                content
            }
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(NiyyahColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .strokeBorder(NiyyahColor.hairline, lineWidth: 1)
        )
    }

    private var loadedImage: UIImage? {
        guard let photoAssetName,
              let url = Bundle.main.url(forResource: photoAssetName, withExtension: "jpg")
        else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
}

#Preview {
    PhotoHeaderCard(photoAssetName: "hadith_intention") {
        Text("إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ")
            .font(.system(size: 22, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .trailing)
        Text("Actions are but by intentions.")
            .font(NiyyahFont.callout)
            .foregroundStyle(NiyyahColor.textSecondary)
    }
    .padding()
    .background(NiyyahColor.canvas)
}
