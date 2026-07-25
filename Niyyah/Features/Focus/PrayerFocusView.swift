import SwiftUI
import Combine
import UIKit

/// A calm, full-screen Prayer Focus session: choose a duration, then a quiet countdown with an
/// optional breathing motion and a silent completion (a gentle haptic, never a sound or a social
/// interaction). Keeps the screen awake while running. Presented as a full-screen cover from the tab
/// shell, so it can also be launched by a widget or App Intent.
struct PrayerFocusView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Phase { case setup, running, complete }
    @State private var phase: Phase = .setup
    @State private var totalSeconds = 600
    @State private var remaining = 600
    @State private var breathing = false

    private let durations = [5, 10, 15, 20]
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // Fixed calm-night palette regardless of app theme, for atmosphere.
    private let nightTop = Color(red: 0.06, green: 0.09, blue: 0.16)
    private let nightBottom = Color(red: 0.02, green: 0.03, blue: 0.07)
    private let nightText = Color(white: 0.94)
    private let nightSecondary = Color(white: 0.66)

    var body: some View {
        ZStack {
            LinearGradient(colors: [nightTop, nightBottom], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            switch phase {
            case .setup: setupView
            case .running: runningView
            case .complete: completeView
            }

            VStack {
                HStack {
                    Spacer()
                    Button { end() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(nightSecondary)
                            .padding(Spacing.sm)
                    }
                    .accessibilityLabel("Close focus")
                }
                Spacer()
            }
            .padding(Spacing.sm)
        }
        .onReceive(timer) { _ in tick() }
        .onChange(of: phase) { _, newValue in
            UIApplication.shared.isIdleTimerDisabled = (newValue == .running)
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .statusBarHidden(true)
    }

    // MARK: - Phases

    private var setupView: some View {
        VStack(spacing: Spacing.xl) {
            VStack(spacing: Spacing.sm) {
                GlowBehind(tint: nightText, diameter: 130) {
                    EightPointStar().stroke(nightText.opacity(0.8), lineWidth: 1.2).frame(width: 64, height: 64)
                }
                Text("A quiet moment").font(.system(.title, design: .serif).weight(.medium)).foregroundStyle(nightText)
                Text("Set aside time to pray, free of distraction.").font(NiyyahFont.callout).foregroundStyle(nightSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Spacing.sm) {
                ForEach(durations, id: \.self) { minutes in
                    Button {
                        start(minutes: minutes)
                    } label: {
                        Text("\(minutes) minutes")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.sm + 2)
                            .background(nightText.opacity(0.08), in: Capsule())
                            .overlay(Capsule().strokeBorder(nightText.opacity(0.18), lineWidth: 1))
                            .foregroundStyle(nightText)
                    }
                }
            }
        }
        .padding(Spacing.xl)
    }

    private var runningView: some View {
        VStack(spacing: Spacing.xl) {
            ZStack {
                ProgressArc(progress: progress, lineWidth: 4, tint: NiyyahColor.emerald)
                    .frame(width: 240, height: 240)
                Circle()
                    .fill(nightText.opacity(0.04))
                    .frame(width: 200, height: 200)
                    .scaleEffect(breathing && !reduceMotion ? 1.08 : 1.0)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 4).repeatForever(autoreverses: true), value: breathing)
                VStack(spacing: Spacing.xxs) {
                    Text(PrayerTimeFormatter.preciseCountdown(Double(remaining)))
                        .font(.system(size: 44, weight: .light, design: .rounded).monospacedDigit())
                        .foregroundStyle(nightText)
                    Text("remaining").font(NiyyahFont.caption).foregroundStyle(nightSecondary)
                }
            }

            Button { end() } label: {
                Text("End early").foregroundStyle(nightSecondary).font(NiyyahFont.callout)
            }
        }
        .onAppear { breathing = true }
    }

    private var completeView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "checkmark.circle").font(.system(size: 54, weight: .thin)).foregroundStyle(NiyyahColor.emerald)
            Text("A moment well spent").font(.system(.title2, design: .serif)).foregroundStyle(nightText)
            Text("May it be accepted.").font(NiyyahFont.callout).foregroundStyle(nightSecondary)
            Button("Done") { dismiss() }
                .buttonStyle(PrimaryButtonStyle(tint: NiyyahColor.emerald))
                .padding(.top, Spacing.md)
                .frame(maxWidth: 220)
        }
        .padding(Spacing.xl)
    }

    // MARK: - Logic

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return Double(totalSeconds - remaining) / Double(totalSeconds)
    }

    private func start(minutes: Int) {
        totalSeconds = minutes * 60
        remaining = totalSeconds
        withAnimation { phase = .running }
        Haptics.soft()
    }

    private func tick() {
        guard phase == .running else { return }
        if remaining > 1 {
            remaining -= 1
        } else {
            remaining = 0
            complete()
        }
    }

    private func complete() {
        Haptics.success()
        withAnimation { phase = .complete }
    }

    private func end() {
        UIApplication.shared.isIdleTimerDisabled = false
        dismiss()
    }
}

#Preview {
    PrayerFocusView()
}
