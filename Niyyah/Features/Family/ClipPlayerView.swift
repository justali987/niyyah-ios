import SwiftUI

/// Plays one clip.
///
/// ## The rules that make this a kids' player and not a feed
/// - **No up-next.** Finishing a clip lands on a still card with one way out: back to the shelf.
///   There is no queue, no recommendation and no autoplay. The child chooses the next clip, or
///   doesn't.
/// - **No scrubber.** Step back and step forward exist so a child can re-hear something; there is no
///   timeline to drag, so there's nothing to skip to the end of.
/// - **The limit is enforced here, mid-clip.** If today's minutes run out while a clip is playing it
///   stops and says so, rather than letting the clip finish and checking afterwards. A limit that
///   only applies between clips isn't a limit.
///
/// Rendering is driven by `TimelineView`, matching how the rest of the app animates against time
/// (`CountdownDial`, `PrepareCard`, `AthanTicker`). Elapsed time is accumulated from tick deltas
/// rather than derived from a start date, so pausing genuinely pauses.
struct ClipPlayerView: View {
    let clip: FamilyClip

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var elapsed: Double = 0
    @State private var isPaused = false
    @State private var limitReached = false
    @State private var lastTick: Date?
    @State private var unflushedSeconds: Double = 0
    @State private var spokenStepID: Int?

    private var settings: SettingsStore { model.settings }
    /// Owned by `AppModel` rather than held in `@State` here, for the same reason `AthanPlayer` is:
    /// it wraps a UIKit/AVFoundation object that wants one stable, main-actor-bound instance.
    private var narrator: ClipNarrator { model.clipNarrator }
    private var steps: [ClipStep] { clip.steps }
    private var isFinished: Bool { elapsed >= clip.duration }

    var body: some View {
        ZStack {
            NiyyahColor.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Spacer(minLength: 0)

                if limitReached {
                    endCard(
                        symbol: "moon.zzz",
                        title: "That's screen time for today",
                        message: "You can watch more tomorrow."
                    )
                } else if isFinished {
                    endCard(
                        symbol: "checkmark.seal",
                        title: "The end",
                        message: "Nicely done."
                    )
                } else {
                    stage
                }

                Spacer(minLength: 0)

                if !isFinished && !limitReached {
                    controls
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.bottom, Spacing.xl)
        }
        .background(clock)
        .onDisappear {
            narrator.stop()
            flushWatchTime()
        }
    }

    // MARK: - Time

    /// An invisible ticker. Four times a second is enough for a caption that changes every five
    /// seconds, and cheap enough not to matter.
    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            Color.clear
                .onChange(of: context.date, initial: true) { _, now in advance(to: now) }
        }
    }

    private func advance(to now: Date) {
        defer { lastTick = now }
        guard let lastTick, !isPaused, !isFinished, !limitReached else { return }

        let delta = max(0, now.timeIntervalSince(lastTick))
        // A large delta means the app was backgrounded or the device slept. Don't bill the child for
        // time they weren't watching, and don't jump the clip forward past several steps.
        guard delta < 2 else { return }

        elapsed += delta
        unflushedSeconds += delta

        // Flush periodically as well as on dismiss, so a force-quit mid-clip doesn't hand back
        // unlimited free minutes.
        if unflushedSeconds >= 5 { flushWatchTime() }

        if !model.familyWatch.hasTimeLeft(
            limitMinutes: settings.familyPreferences.dailyLimitMinutes,
            timeZone: settings.effectiveLocation.timeZone
        ) {
            limitReached = true
            narrator.stop()
            flushWatchTime()
            return
        }

        if isFinished {
            narrator.stop()
            flushWatchTime()
            Haptics.success()
        } else {
            narrateIfStepChanged()
        }
    }

    private func flushWatchTime() {
        guard unflushedSeconds > 0 else { return }
        model.familyWatch.record(
            seconds: unflushedSeconds,
            timeZone: settings.effectiveLocation.timeZone
        )
        unflushedSeconds = 0
    }

    // MARK: - Steps

    /// The step covering `elapsed`, by cumulative duration. Clamped so the final step stays on screen
    /// through any rounding at the very end.
    private var currentStep: ClipStep? {
        guard !steps.isEmpty else { return nil }
        var boundary: Double = 0
        for step in steps {
            boundary += step.seconds
            if elapsed < boundary { return step }
        }
        return steps.last
    }

    private var currentIndex: Int {
        guard let currentStep else { return 0 }
        return steps.firstIndex(where: { $0.id == currentStep.id }) ?? 0
    }

    /// The elapsed time at which a given step begins.
    private func start(of index: Int) -> Double {
        steps.prefix(index).reduce(0) { $0 + $1.seconds }
    }

    private func narrateIfStepChanged() {
        guard settings.familyPreferences.narrationEnabled, let step = currentStep else { return }
        guard spokenStepID != step.id else { return }
        spokenStepID = step.id
        narrator.speak(String(localized: step.caption), locale: settings.locale)
    }

    private func jump(to index: Int) {
        let clamped = min(max(0, index), max(0, steps.count - 1))
        elapsed = start(of: clamped)
        spokenStepID = nil
        narrateIfStepChanged()
        Haptics.light()
    }

    // MARK: - Pieces

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(NiyyahColor.surface, in: Circle())
            }
            .accessibilityLabel("Close")

            Spacer()

            Text(clip.title)
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
                .lineLimit(1)

            Spacer()

            // Balances the close button so the title stays centred.
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.top, Spacing.xs)
    }

    @ViewBuilder
    private var stage: some View {
        switch clip.source {
        case .scene:
            sceneStage
        case .remote:
            // No clip uses this yet. When commissioned animation lands, this branch becomes an
            // AVPlayer — everything around it (limits, gate, shelf, progress) stays as it is.
            endCard(
                symbol: "film",
                title: "Not available yet",
                message: "This one arrives with the next update."
            )
        }
    }

    private var sceneStage: some View {
        VStack(spacing: Spacing.xl) {
            ZStack {
                Circle()
                    .fill(NiyyahColor.emeraldSoft)
                    .frame(width: 220, height: 220)
                Image(systemName: currentStep?.symbol ?? clip.posterSymbol)
                    .font(.system(size: 96, weight: .light))
                    .foregroundStyle(NiyyahColor.emerald)
                    .symbolRenderingMode(.hierarchical)
                    .contentTransition(.opacity)
            }
            .id(currentStep?.id)
            .transition(.opacity)

            VStack(spacing: Spacing.sm) {
                if let arabic = currentStep?.arabic {
                    Text(arabic)
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(NiyyahColor.accent)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, .rightToLeft)
                }

                if let caption = currentStep?.caption {
                    Text(caption)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)

            stepDots
        }
        .animation(.easeInOut(duration: 0.35), value: currentStep?.id)
        .accessibilityElement(children: .combine)
    }

    /// Progress as one dot per step rather than a bar — a bar invites dragging, and there's nothing
    /// to drag to.
    private var stepDots: some View {
        HStack(spacing: 6) {
            ForEach(steps) { step in
                Capsule()
                    .fill(step.id == currentStep?.id ? NiyyahColor.emerald : NiyyahColor.hairline)
                    .frame(width: step.id == currentStep?.id ? 20 : 6, height: 6)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: currentStep?.id)
        .accessibilityHidden(true)
    }

    private var controls: some View {
        HStack(spacing: Spacing.lg) {
            controlButton("arrow.left", label: "Previous step") { jump(to: currentIndex - 1) }

            Button {
                isPaused.toggle()
                if isPaused { narrator.stop() }
                Haptics.light()
            } label: {
                Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(NiyyahColor.onAccent)
                    .frame(width: 72, height: 72)
                    .background(NiyyahColor.accent, in: Circle())
            }
            .accessibilityLabel(isPaused ? "Play" : "Pause")

            controlButton("arrow.right", label: "Next step") { jump(to: currentIndex + 1) }
        }
    }

    private func controlButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(NiyyahColor.accent)
                .frame(width: 56, height: 56)
                .background(NiyyahColor.accentSoft, in: Circle())
        }
        .accessibilityLabel(label)
    }

    private func endCard(symbol: String, title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: symbol)
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(NiyyahColor.emerald)
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: Spacing.xs) {
                Text(title)
                    .font(NiyyahFont.heroTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text(message)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
            .multilineTextAlignment(.center)

            Button("Back to the shelf") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}
