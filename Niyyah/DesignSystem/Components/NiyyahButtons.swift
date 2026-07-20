import SwiftUI

/// Primary call-to-action: a solid accent capsule. Uses `.plain`-style label composition through a
/// `ButtonStyle` so pressed-state scaling is consistent and honours Reduce Motion (SwiftUI drops the
/// scale animation automatically when the button style animation is disabled by the environment).
struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = NiyyahColor.accent
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NiyyahFont.prayerName)
            .foregroundStyle(NiyyahColor.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.sm + 2)
            .padding(.horizontal, Spacing.lg)
            .background(tint.opacity(isEnabled ? 1 : 0.4), in: Capsule())
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Secondary action: a bordered, tinted capsule that reads as quiet next to the primary.
struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = NiyyahColor.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(NiyyahFont.prayerName)
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.sm + 2)
            .padding(.horizontal, Spacing.lg)
            .background(tint.opacity(0.10), in: Capsule())
            .overlay(Capsule().strokeBorder(tint.opacity(0.24), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// A small pill used for toggles / choices (e.g. prayer-log options like "At mosque").
struct ChoiceChip: View {
    let title: LocalizedStringKey
    var systemImage: String?
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(NiyyahFont.callout)
            .padding(.vertical, Spacing.xs)
            .padding(.horizontal, Spacing.sm)
            .background(isOn ? NiyyahColor.accentSoft : Color.clear, in: Capsule())
            .foregroundStyle(isOn ? NiyyahColor.accent : NiyyahColor.textSecondary)
            .overlay(
                Capsule().strokeBorder(
                    isOn ? NiyyahColor.accent.opacity(0.5) : NiyyahColor.hairline,
                    lineWidth: 1
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        Button("I prayed") {}.buttonStyle(PrimaryButtonStyle())
        Button("Adjust method") {}.buttonStyle(SecondaryButtonStyle())
        HStack {
            ChoiceChip(title: "On time", systemImage: "checkmark", isOn: true) {}
            ChoiceChip(title: "At mosque", systemImage: "building.columns", isOn: false) {}
        }
    }
    .padding()
    .background(NiyyahColor.canvas)
}
