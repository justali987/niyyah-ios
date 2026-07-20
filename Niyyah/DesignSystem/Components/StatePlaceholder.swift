import SwiftUI

/// A reusable empty / error / permission state: a soft icon, a short title, a calm message, and an
/// optional action. Every screen uses this so "nothing here yet" and "we need permission" always
/// look intentional rather than broken.
struct StatePlaceholder: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var tint: Color = NiyyahColor.accent
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.12))
                    .frame(width: 64, height: 64)
                Image(systemName: systemImage)
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(tint)
            }

            VStack(spacing: Spacing.xs) {
                Text(title)
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(SecondaryButtonStyle())
                    .fixedSize()
            }
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    StatePlaceholder(
        systemImage: "location.slash",
        title: "Location is off",
        message: "Turn on location to see accurate times, or search for your city.",
        actionTitle: "Search for a city",
        action: {}
    )
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
