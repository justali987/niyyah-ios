import SwiftUI

/// The internal-build screen for confirming the adhan on a device without waiting for a prayer.
///
/// **What it is for.** Three things about the athan can only be established on real hardware: that
/// it plays to the end rather than being cut off, that it plays once rather than looping, and that
/// it arrives at the instant it was scheduled for. `AGENTS.md` (Athan playback) requires all three,
/// and none of them can be observed from a Mac, a simulator, or a test. The only way to see them
/// was to wait for a prayer time — and for the Fajr recitation, to wait for dawn. That is why this
/// requirement sat unverified for a week.
///
/// **It tests the real path, not a simulation of it.** The alarm button schedules a genuine
/// `AlarmKit` alarm through `AdhanAlarmScheduler`, built by the same code that builds a prayer's,
/// with the same sound resolution and the same presentation. Only the fire date and the key differ.
/// A shortcut here would confirm the shortcut.
///
/// **Why it is two different buttons.** They answer different questions and neither answers the
/// other:
///
/// - *Play here* uses `AVAudioPlayer` with the app open. It answers "is the whole recitation in
///   this file, and does the Fajr take really carry *aṣ-ṣalātu khayrun min an-nawm*?" — worth asking
///   because the Fajr *notification* clip is a known copy of the regular one
///   (`docs/family-content-credits.md`), so the Fajr-specific line is exactly the kind of thing that
///   can be missing without anyone noticing.
/// - *Alarm in …* schedules the alarm and then needs the phone **locked and silenced**, which is the
///   state the feature exists for and the state the app cannot observe itself.
///
/// Reachable only when `InternalBuild.isInternal`, so it cannot ship to the App Store.
struct AdhanTestView: View {
    @Environment(AppModel.self) private var model

    /// Fajr by default, because it is the one that cannot otherwise be tested at a civil hour and
    /// the one whose recitation differs.
    @State private var prayer: Prayer = .fajr
    @State private var outcome: AdhanAlarmScheduler.TestOutcome?
    @State private var isScheduling = false
    @State private var chainResult: String?

    private var voice: AthanVoice {
        AthanAudio.resolvedVoice(preferred: model.settings.athanVoice) ?? .default
    }

    private var isAuditioning: Bool {
        model.athan.previewingVoice != nil && model.athan.previewingPrayer == prayer
    }

    var body: some View {
        List {
            Section {
                Picker("Recitation", selection: $prayer) {
                    Text("Fajr").tag(Prayer.fajr)
                    Text("Dhuhr").tag(Prayer.dhuhr)
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Which adhan")
            } footer: {
                Text("Fajr carries aṣ-ṣalātu khayrun min an-nawm. Dhuhr is the ordinary recitation, the one heard at the other four prayers.")
            }

            Section {
                Button {
                    model.athan.preview(voice, prayer: prayer)
                } label: {
                    Label(
                        isAuditioning ? "Stop" : "Play here",
                        systemImage: isAuditioning ? "stop.fill" : "play.fill"
                    )
                }
                .tint(NiyyahColor.accent)
            } header: {
                Text("In the app")
            } footer: {
                Text("Plays the full recording through the app, with the screen on. Confirms what is in the file and that it ends by itself. Says nothing about a locked phone — that is the alarm below.")
            }

            Section {
                Button("Alarm in 20 seconds") { schedule(after: 20) }
                Button("Alarm in 60 seconds") { schedule(after: 60) }
                Button("Cancel the test alarm", role: .destructive) {
                    model.notifications.cancelAdhanTestAlarm()
                    outcome = nil
                }
            } header: {
                Text("As a real alarm")
            } footer: {
                Text(alarmFooter)
            }
            .disabled(isScheduling)

            Section {
                Button("Play the full Fajr chain, starting in 10 seconds") { scheduleChain() }
                Button("Cancel the chain", role: .destructive) {
                    model.notifications.cancelAdhanChainTest()
                    chainResult = nil
                }
                if let chainResult {
                    Text(chainResult)
                        .font(.footnote)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            } header: {
                Text("Chained notifications (what Fajr now does)")
            } footer: {
                Text(chainFooter)
            }

            if let outcome {
                Section {
                    Text(message(for: outcome))
                        .font(.footnote)
                        .foregroundStyle(
                            isScheduled(outcome) ? NiyyahColor.textPrimary : .red
                        )
                } header: {
                    Text("Result")
                }
            }

            Section {
                LabeledContent("Alarm permission", value: authorizationText)
                LabeledContent("Reciter", value: voice.reciterName)
                LabeledContent("Sound file", value: soundFileText)
            } header: {
                Text("What this build has")
            } footer: {
                Text("A missing sound file is why an alarm would not ring. The prayer then keeps its ordinary notification rather than falling silent.")
            }
        }
        .navigationTitle("Test the adhan")
        .onDisappear {
            // Same reason the voice picker stops on the way out: an audition is a two-and-a-half
            // minute recitation, and leaving the screen should end it. The scheduled alarm is
            // deliberately left alone — the whole point is that it survives leaving the app.
            model.athan.stop()
        }
    }

    private var chainFooter: String {
        """
        Schedules the whole Fajr adhan as consecutive Rahmah notifications, each carrying 29 \
        seconds of the recitation, 29 seconds apart. Lock the phone and listen.

        These are the same audio files and the same spacing a real Fajr uses, so what you hear \
        here is what your phone will do at Fajr. Listen for three things: whether the recitation \
        runs continuously or has gaps at the seams, whether it reaches the end, and whether the \
        banners arrive as one group rather than seven separate ones.

        Cancelling leaves real prayer times untouched.
        """
    }

    private func scheduleChain() {
        Task {
            let accepted = await model.notifications.scheduleAdhanChainTest(startingIn: 10)
            let total = NotificationScheduler.chainSegments.count
            chainResult = accepted == total
                ? "\(accepted) of \(total) scheduled. Lock the phone now."
                : "Only \(accepted) of \(total) were accepted — the pending-notification budget is full."
        }
    }

    private var alarmFooter: String {
        """
        Schedules a real prayer-time alarm, the same way a prayer does. \
        Lock the phone and flick the silent switch before it fires — that is the state the feature \
        exists for, and the one the app cannot check itself.

        Watch for three things: it sounds at the second it says below, it plays the recitation \
        through to the end, and it does not start again afterwards.

        Returning to Rahmah will not cancel it.
        """
    }

    private var authorizationText: String {
        switch model.notifications.adhanAlarmAuthorization {
        case .authorized: "Granted"
        case .denied: "Denied — turn it on in Settings"
        case .notDetermined: "Not asked yet — use the Prayer-time alarm switch in More"
        case .unsupported: "Needs iOS 26"
        }
    }

    private var soundFileText: String {
        AthanAudio.alarmSoundFilename(for: prayer, voice: voice) ?? "Missing"
    }

    private func isScheduled(_ outcome: AdhanAlarmScheduler.TestOutcome) -> Bool {
        if case .scheduled = outcome { return true }
        return false
    }

    private func schedule(after delay: TimeInterval) {
        isScheduling = true
        Task {
            outcome = await model.notifications.scheduleAdhanTestAlarm(
                prayer: prayer,
                after: delay,
                voice: voice
            )
            isScheduling = false
        }
    }

    /// Every outcome gets a sentence that says what to do about it. "It didn't work" is what the
    /// person testing already knows.
    private func message(for outcome: AdhanAlarmScheduler.TestOutcome) -> String {
        switch outcome {
        case let .scheduled(date):
            let time = date.formatted(date: .omitted, time: .standard)
            return "Scheduled for \(time). Lock the phone and silence it now."
        case .unsupported:
            return "This iPhone is on iOS 17–25. AlarmKit arrived in iOS 26, so there is no alarm "
                + "to schedule — the prayer uses its ordinary notification instead."
        case .notAuthorized:
            return "Alarm permission has not been granted. Turn on Prayer-time alarm in More first; "
                + "it is the only control that asks."
        case let .missingSound(names):
            return "No alarm sound in the bundle for \(names). The alarm was not scheduled, because "
                + "an alarm ringing with the default chime would be a louder version of the wrong "
                + "thing."
        case let .failed(reason):
            return "AlarmKit refused it: \(reason)"
        }
    }
}
