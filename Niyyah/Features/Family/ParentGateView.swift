import SwiftUI

/// A simple adult gate in front of Family settings: a spelled-out multiplication a pre-reader can't
/// answer ("What is seven times six?"). Spelled-out words rather than digits is the standard trick —
/// a child who can't read yet can still recognise numerals and tap them into a keypad, but can't
/// parse "seven times six".
///
/// This is a *friction* gate of the kind Apple's Kids-Category guidance expects in front of parent
/// areas, not a security boundary — a determined ten-year-old can multiply. The settings behind it
/// deliberately hold nothing dangerous: screen-time limits and an age filter, no purchases, no
/// links out, no data. Anything that would raise the stakes (a web link, a purchase) must not go
/// behind this gate.
///
/// A fresh question is generated each presentation; a wrong answer swaps in a new question rather
/// than counting attempts.
struct ParentGateView<Destination: View>: View {
    @ViewBuilder var destination: () -> Destination

    @Environment(\.dismiss) private var dismiss
    @State private var challenge = ParentGateChallenge.random()
    @State private var entry = ""
    @State private var passed = false
    @State private var shake = false

    var body: some View {
        NavigationStack {
            if passed {
                destination()
            } else {
                gate
            }
        }
    }

    private var gate: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.sm) {
                Image(systemName: "person.badge.key")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(NiyyahColor.accent)

                Text("For a grown-up")
                    .font(NiyyahFont.heroTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)

                Text(challenge.question)
                    .font(NiyyahFont.body)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
            .multilineTextAlignment(.center)

            Text(entry.isEmpty ? " " : entry)
                .font(NiyyahFont.heroCountdown)
                .foregroundStyle(NiyyahColor.textPrimary)
                .offset(x: shake ? -8 : 0)

            keypad

            Spacer()

            Button("Not now") { dismiss() }
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textTertiary)
                .padding(.bottom, Spacing.lg)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }

    private var keypad: some View {
        VStack(spacing: Spacing.sm) {
            ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.self) { row in
                HStack(spacing: Spacing.sm) {
                    ForEach(row, id: \.self) { digit in key(digit) }
                }
            }
            HStack(spacing: Spacing.sm) {
                Color.clear.frame(width: 72, height: 56)
                key(0)
                Button {
                    entry = String(entry.dropLast())
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .frame(width: 72, height: 56)
                }
                .accessibilityLabel("Delete")
            }
        }
    }

    private func key(_ digit: Int) -> some View {
        Button {
            guard entry.count < 3 else { return }
            entry.append(String(digit))
            checkIfComplete()
        } label: {
            Text(String(digit))
                .font(.system(.title2, design: .rounded).weight(.medium))
                .foregroundStyle(NiyyahColor.textPrimary)
                .frame(width: 72, height: 56)
                .background(NiyyahColor.surface, in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
        }
    }

    private func checkIfComplete() {
        guard entry.count >= String(challenge.answer).count else { return }
        if Int(entry) == challenge.answer {
            Haptics.success()
            withAnimation { passed = true }
        } else {
            Haptics.warning()
            entry = ""
            challenge = .random()
            withAnimation(.default.repeatCount(3, autoreverses: true).speed(4)) { shake = true }
            withAnimation(.default.delay(0.3)) { shake = false }
        }
    }
}

/// The arithmetic itself, separated from the view so tests can pin its guarantees (spelled-out
/// words, two-digit answers) without rendering anything.
struct ParentGateChallenge: Equatable {
    let question: LocalizedStringResource
    let answer: Int

    /// Factors chosen so every answer has two digits (≥ 3×7) — single-digit answers are guessable by
    /// mashing one key.
    static func random() -> ParentGateChallenge {
        let pairs: [(Int, Int)] = [(3, 7), (3, 8), (3, 9), (4, 6), (4, 7), (4, 8), (4, 9), (6, 7), (6, 8), (7, 7), (7, 8), (8, 9)]
        let (a, b) = pairs.randomElement() ?? (6, 7)
        return ParentGateChallenge(
            question: "What is \(spelled(a)) times \(spelled(b))?",
            answer: a * b
        )
    }

    static func spelled(_ n: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        return (0...9).contains(n) ? String(localized: String.LocalizationValue(words[n])) : String(n)
    }
}
