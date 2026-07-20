import SwiftUI

/// The single card surface used across the app: a soft, low-contrast container with a hairline
/// border instead of a heavy shadow (quiet, not glassy). Everything visual about a "card" lives here
/// so spacing and radius stay consistent.
struct NiyyahCard<Content: View>: View {
    var padding: CGFloat = Spacing.md
    @ViewBuilder var content: Content

    var body: some View {
        // Wrap in a VStack so cards that pass several top-level children stack vertically rather than
        // overlapping. Single-child cards are unaffected.
        VStack(alignment: .leading, spacing: Spacing.sm) {
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NiyyahColor.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .strokeBorder(NiyyahColor.hairline, lineWidth: 1)
        )
    }
}

/// A titled section wrapper: a small uppercase-free heading above a card. Keeps the Today/Journey
/// screens rhythmically consistent.
struct NiyyahSection<Content: View>: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            content
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Spacing.lg) {
            NiyyahSection(title: "Today", subtitle: "A calm start") {
                NiyyahCard {
                    Text("Card content")
                        .foregroundStyle(NiyyahColor.textPrimary)
                }
            }
        }
        .padding()
    }
    .background(NiyyahColor.canvas)
}
