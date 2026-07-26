import SwiftUI

/// A simple tap counter for dhikr. Deliberately not gamified — no daily target, no streak, no "become
/// a better Muslim" framing (see the competitor teardown that flagged this pattern). Just count, feel
/// a gentle pulse every 33 (the traditional tasbih set size), and reset whenever you like.
struct TasbihCounterView: View {
    @State private var count = 0
    @State private var phraseIndex = 0

    private let phrases: [(arabic: String, transliteration: String, translation: LocalizedStringResource)] = [
        ("سُبْحَانَ اللَّهِ", "Subḥān Allāh", "Glory be to Allah"),
        ("الْحَمْدُ لِلَّهِ", "Alḥamdu lillāh", "Praise be to Allah"),
        ("اللَّهُ أَكْبَرُ", "Allāhu akbar", "Allah is the Greatest")
    ]

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Picker("Phrase", selection: $phraseIndex) {
                ForEach(phrases.indices, id: \.self) { i in
                    Text(phrases[i].transliteration).tag(i)
                }
            }
            .pickerStyle(.segmented)

            VStack(spacing: Spacing.xs) {
                Text(phrases[phraseIndex].arabic)
                    .font(.system(size: 34, weight: .medium))
                    .environment(\.layoutDirection, .rightToLeft)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text(phrases[phraseIndex].translation)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }

            Spacer(minLength: 0)

            Button {
                tap()
            } label: {
                GlowBehind(tint: NiyyahColor.accent, diameter: 260) {
                    ZStack {
                        Circle().fill(NiyyahColor.accentSoft).frame(width: 220, height: 220)
                        Circle().strokeBorder(NiyyahColor.accent.opacity(0.3), lineWidth: 1.5).frame(width: 220, height: 220)
                        VStack(spacing: 4) {
                            Text("\(count)")
                                .font(.system(size: 56, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(NiyyahColor.accent)
                                .contentTransition(.numericText())
                            Text("of 33")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textTertiary)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Tap to count")
            .accessibilityValue("\(count)")

            Spacer(minLength: 0)

            Button("Reset") { reset() }
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
        }
        .padding(Spacing.screenMargin)
        .frame(maxHeight: .infinity)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Tasbih")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: phraseIndex) { _, _ in reset() }
    }

    private func tap() {
        withAnimation(.easeOut(duration: 0.15)) { count += 1 }
        if count % 33 == 0 {
            Haptics.success()
        } else {
            Haptics.light()
        }
    }

    private func reset() {
        withAnimation { count = 0 }
        Haptics.soft()
    }
}

#Preview {
    NavigationStack { TasbihCounterView() }
}
