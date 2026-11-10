import SwiftUI

/// Choosing which recorded call to prayer Rahmah plays — by ear, not by reading a name.
///
/// Selecting a row starts it playing. That is the screen's whole reason to exist: nobody can pick a
/// reciter from a label, and the alternative is choosing blind and then waiting until the next
/// prayer to discover what you chose. Tapping the row that is already sounding stops it.
///
/// One voice ships today, so this list has one row. Keeping it a list rather than collapsing it to
/// a line of text is deliberate — the reciter's name belongs beside the control that plays him
/// (`AthanVoice` says why), and a second commissioned voice should be four files and a case, not a
/// screen that has to be rebuilt.
struct AthanVoiceView: View {
    @Environment(AppModel.self) private var model

    /// Built from what is actually in the bundle, never from `AthanVoice.allCases`: a row that
    /// cannot play is worse than no row, because tapping it would look like a broken app rather
    /// than a missing file.
    private var voices: [AthanVoice] { AthanAudio.availableVoicesInBundle }

    var body: some View {
        List {
            if voices.isEmpty {
                // Reachable only if the audio were stripped from a build while this screen stayed
                // navigable. Says so plainly rather than showing an empty list.
                Section {
                    Text("This build doesn't include a recorded adhan, so there's nothing to choose between. Your prayer reminders will still arrive with the default sound.")
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Section {
                    ForEach(voices) { voice in
                        Button { select(voice) } label: { row(voice) }
                            .buttonStyle(.plain)
                            .listRowBackground(NiyyahColor.surface)
                    }
                } header: {
                    Text("Reciter")
                } footer: {
                    // Three things worth knowing, none of them obvious from a list of one name.
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Tap a name to hear it. The same recitation plays inside Rahmah and as the sound on your prayer reminders.")
                        Text("Fajr has its own recording. The call at dawn includes a line the other four don't — *aṣ-ṣalātu khayrun min an-nawm*, \"prayer is better than sleep\" — so Rahmah plays the Fajr recitation at Fajr. The sample here is the ordinary one.")
                        Text("Rahmah ships one recitation, commissioned for it, with the reciter's rights assigned in writing. It isn't lifted from a broadcast or another app.")
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Adhan voice")
        .navigationBarTitleDisplayMode(.inline)
        // A preview is a two-and-a-half-minute recitation. Leaving the screen has to stop it, or the
        // adhan follows the user around the app with no visible control to silence it.
        .onDisappear { model.athan.stop() }
    }

    private func row(_ voice: AthanVoice) -> some View {
        let isSounding = model.athan.previewingVoice == voice
        let isChosen = model.settings.athanVoice == voice

        return HStack(spacing: Spacing.sm) {
            Image(systemName: isSounding ? "pause.circle.fill" : "play.circle")
                .font(.system(size: 22))
                .foregroundStyle(NiyyahColor.accent)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 2) {
                // `verbatim`: a person's name is not a localizable string. See `AthanVoice`.
                Text(verbatim: voice.reciterName)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text(voice.treatment)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }

            Spacer(minLength: Spacing.xs)

            if isChosen {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(NiyyahColor.accent)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: voice.reciterName))
        .accessibilityValue(isChosen ? Text("Selected") : Text("Not selected"))
        .accessibilityHint(Text("Plays a sample and chooses this voice"))
        .accessibilityAddTraits(.isButton)
    }

    /// Choosing and auditioning are the same tap.
    ///
    /// The selection is written first and the sample started second, so the checkmark moves the
    /// instant the finger lifts rather than waiting on `AVAudioPlayer`. The write reschedules the
    /// notifications on its own — `SettingsStore.commit` bumps `revision`, which `AppModel`
    /// observes — because the chosen voice is also the sound attached to every prayer reminder.
    private func select(_ voice: AthanVoice) {
        if model.settings.athanVoice != voice {
            model.settings.athanVoice = voice
        }
        model.athan.preview(voice)
    }
}

#Preview {
    NavigationStack { AthanVoiceView() }
        .environment(AppModel.preview)
}
