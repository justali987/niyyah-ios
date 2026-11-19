import AVFoundation
import SwiftUI

/// Plays one clip — a native scene or a licensed remote video.
///
/// ## The rules that make this a kids' player and not a feed
/// - **No up-next.** Finishing a clip lands on a still card with one way out: back to the shelf.
///   There is no queue, no recommendation and no autoplay. The child chooses the next clip, or
///   doesn't.
/// - **No scrubber.** Step back/forward (scenes) or a bounded ±10s skip (video) exist so a child
///   can re-hear something; there is no timeline to drag, so there's nothing to drag to the end of.
///   This is also why the video path uses a bare `AVPlayerLayer` and not `VideoPlayer` — see
///   `ClipVideoSurface`.
/// - **The limit is enforced here, mid-clip.** If today's minutes run out while a clip is playing it
///   stops and says so, rather than letting the clip finish and checking afterwards. A limit that
///   only applies between clips isn't a limit. For video, time is billed only while the player is
///   actually playing — buffering and pauses are free.
///
/// Rendering is driven by `TimelineView`, matching how the rest of the app animates against time
/// (`CountdownDial`, `PrepareCard`, `AthanTicker`). For scenes, elapsed time is accumulated from
/// tick deltas rather than derived from a start date, so pausing genuinely pauses; for video, the
/// same ticks read the player's own clock instead, so `elapsed` never disagrees with what's on
/// screen.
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
    /// Present only for a `.remote` clip.
    @State private var videoPlayer: AVPlayer?

    private var settings: SettingsStore { model.settings }
    /// Owned by `AppModel` rather than held in `@State` here, for the same reason `AthanPlayer` is:
    /// it wraps a UIKit/AVFoundation object that wants one stable, main-actor-bound instance.
    private var narrator: ClipNarrator { model.clipNarrator }
    private var steps: [ClipStep] { clip.steps }
    private var isRemote: Bool { if case .remote = clip.source { true } else { false } }
    /// The 0.3s grace on video keeps a stream whose real duration is a frame or two short of the
    /// declared one from hanging one tick before the end card.
    private var isFinished: Bool { elapsed >= clip.duration - (isRemote ? 0.3 : 0) }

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
                } else if model.athan.isSoundingAthan {
                    // Read live rather than latched into @State: the card appears and goes away with
                    // the call itself, and there is no flag left over to go stale if the athan is
                    // stopped from the Today banner instead of finishing.
                    endCard(
                        symbol: "speaker.wave.2",
                        title: "It’s adhan time",
                        message: "The call to prayer is sounding. The clip will be here when it finishes."
                    )
                } else {
                    stage
                }

                Spacer(minLength: 0)

                if !isFinished && !limitReached && !model.athan.isSoundingAthan {
                    controls
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.bottom, Spacing.xl)
        }
        .background(clock)
        .onDisappear {
            narrator.stop()
            videoPlayer?.pause()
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
        // The athan outranks a cartoon. Pausing rather than ending keeps the child’s place in the
        // clip, and leaving it paused after the call has finished is this player’s own rule rather
        // than an oversight: nothing in here starts by itself.
        if model.athan.isSoundingAthan, !isPaused, !isFinished, !limitReached {
            setPaused(true)
        }

        defer { lastTick = now }
        guard let lastTick, !isPaused, !isFinished, !limitReached else { return }

        let delta = max(0, now.timeIntervalSince(lastTick))
        // A large delta means the app was backgrounded or the device slept. Don't bill the child for
        // time they weren't watching, and don't jump the clip forward past several steps.
        guard delta < 2 else { return }

        if isRemote {
            // Video: the player's clock is the truth for position, and billing counts only while
            // it's genuinely playing — a stalled buffer isn't the child's screen time.
            guard let videoPlayer else { return }
            elapsed = videoPlayer.currentTime().seconds
            guard videoPlayer.timeControlStatus == .playing else { return }
            unflushedSeconds += delta
        } else {
            elapsed += delta
            unflushedSeconds += delta
        }

        // Flush periodically as well as on dismiss, so a force-quit mid-clip doesn't hand back
        // unlimited free minutes.
        if unflushedSeconds >= 5 { flushWatchTime() }

        if !model.familyWatch.hasTimeLeft(
            limitMinutes: settings.familyPreferences.dailyLimitMinutes,
            timeZone: settings.effectiveLocation.timeZone
        ) {
            limitReached = true
            narrator.stop()
            videoPlayer?.pause()
            flushWatchTime()
            return
        }

        if isFinished {
            narrator.stop()
            videoPlayer?.pause()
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

    /// The video counterpart of `jump(to:)`: a bounded skip, clamped to the start. Skipping forward
    /// repeatedly can reach the end — that's fine; it's bounded and deliberate, unlike a scrubber.
    private func skip(by seconds: Double) {
        guard let videoPlayer else { return }
        let target = max(0, videoPlayer.currentTime().seconds + seconds)
        videoPlayer.seek(
            to: CMTime(seconds: target, preferredTimescale: 600),
            toleranceBefore: .zero,
            toleranceAfter: .zero
        )
        Haptics.light()
    }

    private func setPaused(_ paused: Bool) {
        isPaused = paused
        if isRemote {
            paused ? videoPlayer?.pause() : videoPlayer?.play()
        } else if paused {
            narrator.stop()
        }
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
        case .remote(let url, _):
            videoStage(url: url)
        }
    }

    private func videoStage(url: URL) -> some View {
        VStack(spacing: Spacing.lg) {
            Group {
                if let videoPlayer {
                    ClipVideoSurface(player: videoPlayer)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)
            .background(Color.black, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))

            // Licensed content is always credited where it plays, not only in a settings screen —
            // typically a condition of the permission, and the honest thing regardless.
            if let credit = clip.credit {
                Text(credit)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
            }
        }
        .onAppear {
            guard videoPlayer == nil else { return }
            let player = AVPlayer(url: url)
            // The one autoplay in this player: the clip the child just chose. Not a feed.
            player.play()
            videoPlayer = player
        }
    }

    private var sceneStage: some View {
        VStack(spacing: Spacing.xl) {
            Group {
                if let step = currentStep {
                    ClipStepIllustration(step: step, fallbackSymbol: clip.posterSymbol)
                }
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
            if isRemote {
                controlButton("gobackward.10", label: "Back ten seconds") { skip(by: -10) }
            } else {
                controlButton("arrow.left", label: "Previous step") { jump(to: currentIndex - 1) }
            }

            Button {
                setPaused(!isPaused)
            } label: {
                Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(NiyyahColor.onAccent)
                    .frame(width: 72, height: 72)
                    .background(NiyyahColor.accent, in: Circle())
            }
            .accessibilityLabel(isPaused ? "Play" : "Pause")

            if isRemote {
                controlButton("goforward.10", label: "Forward ten seconds") { skip(by: 10) }
            } else {
                controlButton("arrow.right", label: "Next step") { jump(to: currentIndex + 1) }
            }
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
