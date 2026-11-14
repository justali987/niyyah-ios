import SwiftUI

/// A simple tap counter for dhikr. Deliberately not gamified — no daily target, no streak, no "become
/// a better Muslim" framing (see the competitor teardown that flagged this pattern). Just count, feel
/// a gentle pulse every 33 (the traditional tasbih set size), and reset whenever you like.
struct TasbihCounterView: View {
    /// Persisted, not view state. A tasbih is counted over minutes, and the count used to be a
    /// plain `@State` on a screen inside a tab — so glancing at the prayer times, or taking a call,
    /// destroyed the view and silently threw the count away. Only Reset clears it now, and changing
    /// the phrase, which has always meant starting a new set.
    ///
    /// `@AppStorage` rather than `SettingsStore`: every write to that store bumps a revision that
    /// reschedules notifications and reloads every widget timeline. Reasonable once for a setting;
    /// absurd on the thirty-third tap of a dhikr.
    @AppStorage("tasbih.count") private var count = 0

    /// Stored alongside the count, because the two only mean anything together — reopening to 57
    /// under the wrong phrase would be a worse bug than losing the count was.
    @AppStorage("tasbih.phraseIndex") private var phraseIndex = 0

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
