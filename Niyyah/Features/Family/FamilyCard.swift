import SwiftUI

/// The Today screen's doorway to the Family shelf. Exists only while the parent has the section
/// switched on, in the same way `PrepareCard` simply isn't there outside its window — no locked
/// placeholder, no upsell.
///
/// The card reads differently depending on what a tap will find: open, waiting on today's prayer, or
/// out of minutes — so a parent handing the phone over knows before the child does.
struct FamilyCard: View {
    let statusMessage: LocalizedStringKey?
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            NiyyahCard {
                HStack(spacing: Spacing.sm) {
                    ZStack {
                        Circle().fill(NiyyahColor.emeraldSoft).frame(width: 32, height: 32)
                        Image(systemName: "figure.2.and.child.holdinghands")
                            .font(.system(size: 14))
                            .foregroundStyle(NiyyahColor.emerald)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Family")
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)
                        Text(statusMessage ?? "Short clips about wudu, prayer and everyday words.")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: Spacing.xs)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        FamilyCard(statusMessage: nil) {}
        FamilyCard(statusMessage: "Opens once today's prayer is logged.") {}
        FamilyCard(statusMessage: "Screen time is done for today.") {}
    }
    .padding()
    .background(NiyyahColor.canvas)
}
