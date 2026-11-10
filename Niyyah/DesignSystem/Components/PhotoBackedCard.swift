import SwiftUI

/// A card with a curated photo background and a bottom gradient scrim so text stays legible — the
/// "lively" alternative to `NiyyahCard`'s flat surface, used sparingly for mood-driven content
/// (Ramadan's daily card) rather than everywhere. Photos are loose bundled JPEGs (not an asset
/// catalog), recorded as Unsplash License in `docs/family-content-credits.md` — note that is a
/// claim carried forward from an earlier version of this comment, not a verified source list, and
/// the register says so plainly. They are loaded the same way the bundled audio files are
/// (`Bundle.main.url(forResource:withExtension:)`), since SwiftUI's `Image(_:)` resolves only
/// asset-catalog entries, not loose bundle resources.
struct PhotoBackedCard<Content: View>: View {
    /// Optional because not every card has a photo. `ramadan_small_acts` was removed for rights
    /// reasons (see `docs/family-content-credits.md`) and its card now renders photoless, so this
    /// has to be a state the type can express rather than a dangling asset name.
    let photoAssetName: String?
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            photo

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
        if let photoAssetName,
           let url = Bundle.main.url(forResource: photoAssetName, withExtension: "jpg"),
           let uiImage = UIImage(contentsOfFile: url.path) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            // No photo, or a renamed one. Deliberately a fixed deep navy rather than the adaptive
            // surface token: the caller's text is hard-coded white (see `RamadanView`), so this
            // background cannot follow light/dark without the text becoming unreadable in one of
            // them. Navy into ink keeps a photoless card looking designed rather than failed.
            LinearGradient(
                colors: [
                    Color(red: 0.141, green: 0.196, blue: 0.318),
                    Color(red: 0.071, green: 0.082, blue: 0.102)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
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
