import SwiftUI
import SwiftData

/// Tab 4. Settings and the app's quieter surfaces, as a calm grouped list. Prayer-time transparency
/// (Calculation), reminders, appearance/language, privacy (the tracking master switch + data
/// deletion), Prayer Focus, and About.
struct MoreView: View {
    @Environment(AppModel.self) private var model
    @State private var showDeleteConfirm = false
    @State private var showMethodSheet = false
    @State private var showFamilyGate = false
    @State private var showReport = false
    /// Raised when the system refuses the alarm permission, so the switch flicking back off
    /// is explained rather than looking like it failed to register the tap.
    @State private var alarmPermissionDenied = false

    /// Read through one property rather than inline at each use, so the controls and the footer
    /// sentence that describes them cannot disagree about whether this build has an athan.
    private var athanAudioAvailable: Bool { AthanAudio.current.hasAny }

    /// The reciter actually in force, which is not always the one stored: a build that shipped
    /// without a given voice falls back rather than naming audio it cannot play
    /// (`AthanAudio.resolvedVoice`). Empty when there is nothing to name, which only happens in a
    /// build with no athan at all — where this row is not shown either.
    private var chosenVoiceName: String {
        AthanAudio.resolvedVoice(preferred: model.settings.athanVoice)?.reciterName ?? ""
    }

    /// The athan sentence is dropped when no athan is bundled, because it would be describing
    /// behaviour this build does not have.
    ///
    /// The middle case says the quiet part out loud. It used to promise only that "you'll hear a
    /// short one through the notification", which left people to discover for themselves that
    /// iOS cuts that clip off after a few seconds — and then to read it as Rahmah being broken.
    /// Naming the limit, and naming the switch that escapes it, is the difference between a
    /// constraint and a defect.
    ///
    /// **The alarm case says it holds until you stop it, again.** That line was removed once, on
    /// the reasoning that it described the mechanism rather than what a person gets and read like
    /// a warning about being nagged. Reported from a device on 2 December 2026, that reasoning was
    /// wrong: the prayer arrives as a full-screen system alarm with an alarm icon, and the sound
    /// repeats until Stop is slid. The owner's words were *"it should come out as an app
    /// notification"* and *"secondly it loops"* — both of which the sentence had promised away.
    ///
    /// Neither is a defect Rahmah can fix. `AlarmKit` is the Clock-alarm facility, so the alarm UI
    /// is the facility rather than a style, and its API carries no control over repetition
    /// (checked against `AlarmConfiguration` and `AlarmPresentation`). So the honest thing is for
    /// the switch to describe them, which is what this does: what you get, what it looks like, and
    /// how to end it. A limitation named is a constraint; the same limitation unnamed is what a
    /// person reports as a bug.
    private var todayFooter: LocalizedStringKey {
        guard athanAudioAvailable else {
            return "Live Activity only refreshes when you open Rahmah."
        }
        if alarmSupported && model.settings.fullAdhanAlarmEnabled {
            return "Live Activity only refreshes when you open Rahmah. The adhan plays at every prayer time, whether your iPhone is locked, silenced or asleep, and whether or not Rahmah is open. It arrives as a full-screen alarm, like the Clock app's, and keeps sounding until you slide Stop."
        }
        // Rewritten 14 December 2026, when Fajr stopped behaving like the other four. The sentence
        // this replaced described one clip cut short by the banner retracting, which is still true
        // of Dhuhr through Isha and no longer true of Fajr: the Fajr adhan now arrives as seven
        // consecutive notification segments and plays to its end on a locked phone. Saying so is
        // the difference between a person expecting seven seconds and getting three minutes, or
        // expecting three minutes at Maghrib and getting seven seconds.
        return "Live Activity only refreshes when you open Rahmah. The full adhan plays while the app is open. At Fajr the whole adhan also plays through the notification if your iPhone is locked. At the other four prayers iOS plays a short clip and stops it when the banner goes."
    }

    /// Whether this iPhone has `AlarmKit` at all. Below iOS 26 the alarm control is not shown,
    /// rather than shown and refusing to work.
    ///
    /// `FeatureFlags.prayerTimeAlarm` is ANDed in so the control disappears everywhere at once —
    /// the switch, the caption beside it and the Today footer that describes the alarm all read
    /// this one property. See that flag for why the alarm was withdrawn; the short version is that
    /// it works exactly as `AlarmKit` intends and `AlarmKit` is not what this app wants.
    private var alarmSupported: Bool { FeatureFlags.prayerTimeAlarm && AdhanAlarmScheduler.isSupported }

    /// What turning the alarm on actually does, shown before it is turned on.
    ///
    /// A stored constant rather than an inline literal: this body is long, and a `Text` built from
    /// joined literals is what tipped the Quran display sheet past the type-checker's budget on
    /// 2 December 2026.
    private static let alarmCaption = LocalizedStringKey("Plays the whole adhan, but as a full-screen alarm with an alarm icon, sounding until you slide Stop. iOS offers no way to make it quieter or to stop it repeating.")

    /// The alarm switch asks the system before it writes anything, in the same shape as the
    /// master reminders switch in `NotificationSettingsView`.
    ///
    /// A plain `$settings.fullAdhanAlarmEnabled` would write `true` the instant it was touched and
    /// leave the setter to write `false` back when the system refused — a switch that visibly turns
    /// itself off again. Through a binding the preference only ever holds a state permission has
    /// actually been granted for.
    private var alarmBinding: Binding<Bool> {
        Binding(
            get: { model.settings.fullAdhanAlarmEnabled },
            set: { on in Task { await setAlarmEnabled(on) } }
        )
    }

    /// Switching *off* must never prompt, or someone who declined could never reach the control
    /// again. Only switching on asks.
    ///
    /// Permission is settled before the preference is written, and that order matters: writing it
    /// bumps `settings.revision`, which is what `MainTabView` watches to re-plan notifications. Ask
    /// first and the reschedule it triggers is the first one able to register alarms at all; write
    /// first and that reschedule runs while permission is still undetermined, registering nothing
    /// and leaving the feature switched on but silent until something else happened to re-plan.
    private func setAlarmEnabled(_ on: Bool) async {
        guard on else {
            model.settings.fullAdhanAlarmEnabled = false
            return
        }
        let state = await model.notifications.requestAdhanAlarmAuthorization()
        let granted = state == .authorized
        model.settings.fullAdhanAlarmEnabled = granted
        alarmPermissionDenied = !granted
    }

    var body: some View {
        @Bindable var settings = model.settings

        NavigationStack {
            List {
                Section("Times") {
                    NavigationLink { CalculationSettingsView() } label: {
                        settingRow("slider.horizontal.3", "Calculation", value: settings.prayerPreferences.method.displayName)
                    }
                    Button { showMethodSheet = true } label: {
                        settingRow("location", "Location", value: settings.effectiveLocation.placeName)
                    }
                    .tint(NiyyahColor.textPrimary)
                }

                Section {
                    Toggle(isOn: $settings.prepareCardEnabled) {
                        Label("Show the Prepare card", systemImage: "sparkles")
                    }
                    NavigationLink { NotificationSettingsView() } label: {
                        settingRow("bell", "Reminders", value: settings.notificationPreferences.isEnabled ? String(localized: "On") : String(localized: "Off"))
                    }
                    Toggle(isOn: $settings.liveActivityEnabled) {
                        Label("Live Activity", systemImage: "clock.badge")
                    }
                    // Gated on an athan asset actually being bundled. With neither file present the
                    // toggle governs nothing — `AthanPlayer.syncPlayback` returns early and the
                    // at-time notification falls back to the default sound — so it would read as a
                    // broken feature rather than a disabled one. The stored preference is left
                    // untouched on purpose, so it survives a build shipped without audio and applies
                    // again the moment a licensed recording lands.
                    if athanAudioAvailable {
                        Toggle(isOn: $settings.athanEnabled) {
                            Label("Play the adhan", systemImage: "speaker.wave.2")
                        }
                        if settings.athanEnabled {
                            // Named, not anonymous. "Play the athan" credited nobody and said
                            // nothing about whose voice it is — and the one thing that makes this
                            // audio distributable at all is that it was commissioned from a named
                            // reciter (docs/ATHAN-AUDIO-AUDIT.md). The row carries his name out of
                            // Credits and puts it where it is actually heard.
                            NavigationLink { AthanVoiceView() } label: {
                                settingRow("waveform", "Adhan voice", value: chosenVoiceName)
                            }
                            .padding(.leading, Spacing.md)
                            Toggle(isOn: $settings.playAthanDuringFocus) {
                                Label("Play during Prayer Focus", systemImage: "moon.circle")
                            }
                            .padding(.leading, Spacing.md)
                            // Gated on iOS 26, where `AlarmKit` exists. This is the only control
                            // in the app that deliberately overrides silent mode and Focus, so it
                            // sits behind the adhan switch it belongs to and starts off.
                            if alarmSupported {
                                Toggle(isOn: alarmBinding) {
                                    Label("Prayer-time alarm", systemImage: "alarm")
                                }
                                .padding(.leading, Spacing.md)
                                // Said here, beside the switch, and not only in the section footer.
                                // The footer describes the alarm *once it is on*; someone deciding
                                // whether to turn it on was shown the other sentence entirely, and
                                // so met the full-screen alarm and the repeating sound without
                                // warning. This is the one control in Rahmah that overrides silent
                                // mode and Focus, so meeting it unwarned is the worst case.
                                Text(Self.alarmCaption)
                                    .font(NiyyahFont.caption)
                                    .foregroundStyle(NiyyahColor.textTertiary)
                                    .padding(.leading, Spacing.md)
                            }
                        }
                    }
                    // Was its own section seven rows further down, which made the one always-available
                    // way to start a Focus session hard to find — the Prepare card's button only
                    // appears in the 30 minutes before a prayer.
                    Button {
                        model.shouldStartFocus = true
                    } label: {
                        Label("Start Prayer Focus", systemImage: "moon.circle")
                    }
                    .tint(NiyyahColor.accent)
                } header: {
                    Text("Today")
                } footer: {
                    // Condensed from a five-sentence paragraph. Both honest limitations are kept —
                    // the Live Activity's staleness and the athan's foreground-only full playback —
                    // because they're things a user would otherwise experience as bugs. The rest was
                    // implementation detail (no push server) that doesn't change what to expect.
                    Text(todayFooter)
                }

                Section {
                    // Storage key stays `hadithOfDayEnabled` deliberately even though the card now
                    // rotates hourly rather than daily — renaming it would fail to decode every
                    // already-saved settings blob. Only the visible label changed.
                    Toggle(isOn: $settings.hadithOfDayEnabled) {
                        Label("Rotating hadith", systemImage: "text.book.closed")
                    }
                    Toggle(isOn: $settings.adhkarWidgetEnabled) {
                        Label("Supplications on widget", systemImage: "rectangle.on.rectangle")
                    }
                } header: {
                    Text("Islamic content")
                } footer: {
                    Text("Every phrase shown carries its exact source reference.")
                }

                Section {
                    Button { showFamilyGate = true } label: {
                        settingRow(
                            "figure.2.and.child.holdinghands",
                            "Family",
                            value: settings.familyPreferences.isEnabled ? String(localized: "On") : String(localized: "Off")
                        )
                    }
                    .tint(NiyyahColor.textPrimary)
                } footer: {
                    Text("Narrated clips for children. Behind a grown-up question, with a daily limit you set.")
                }

                // An ordinary preference now, worded as one, sitting beside the other things a person
                // can decide to see or not see. It reads as a product choice because it is one: some
                // people will not want a card asking about nearby mosques on their home screen.
                //
                // The second route into Prayer Assistant that used to live here is gone. Today owns
                // discovery and its card carries "See nearby places" through to the same screen, so a
                // duplicate entry buried under More was one path too many — and the only one a user
                // had to go looking for.
                //
                // The toggle itself stays rather than being hidden. It is still the feature's single
                // gate and still the rollback: off, nothing appears on Today, and the detail screen is
                // unreachable. Hiding it would also strand anyone who had already switched it off,
                // with no way back.
                // Withheld from 1.0 — see `FeatureFlags.nearbyPrayerSpaces`. The whole section goes,
                // toggle and footer, because the feature behind it is not offered this version. The
                // stored preference is deliberately left untouched so a tester's choice returns with
                // the feature.
                if FeatureFlags.nearbyPrayerSpaces {
                    Section {
                        Toggle(isOn: $settings.prayerIntelligencePreferences.isEnabled) {
                            Label("Nearby prayer spaces", systemImage: "location.magnifyingglass")
                        }
                    } footer: {
                        Text("Shows a card on Today that can find mosques and prayer rooms around you, with how long they take to walk to. Nothing is searched until you ask.")
                    }
                }

                Section("Appearance") {
                    Picker(selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0) }
                    } label: {
                        Label("Language", systemImage: "globe")
                    }
                    Picker(selection: $settings.colorSchemePreference) {
                        ForEach(ColorSchemePreference.allCases) { Text($0.displayName).tag($0) }
                    } label: {
                        Label("Theme", systemImage: "circle.lefthalf.filled")
                    }
                    Toggle(isOn: $settings.hapticsEnabled) {
                        Label("Haptics", systemImage: "hand.tap")
                    }
                }

                Section("Privacy") {
                    Toggle(isOn: $settings.trackingEnabled) {
                        Label("Prayer logging & patterns", systemImage: "checkmark.seal")
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete prayer history", systemImage: "trash")
                    }
                    NavigationLink { PrivacyView() } label: {
                        Label("How Rahmah handles your data", systemImage: "lock.shield")
                    }
                }

                Section("About") {
                    NavigationLink { AboutView() } label: {
                        Label("About Rahmah", systemImage: "info.circle")
                    }
                    // Folded in from its own single-row section — it doesn't warrant a section of its
                    // own, and grouping it here shortens the list without hiding it.
                    // Required, not decorative: alquran.cloud's terms ask that a republished
                    // translation name its translator, and the app quotes scripture, hadith and a
                    // published translation it did not write.
                    NavigationLink { CreditsView() } label: {
                        Label("Credits", systemImage: "text.book.closed")
                    }
                    ShareLink(item: shareMessage) {
                        Label("Share Rahmah", systemImage: "square.and.arrow.up")
                    }
                    // Here rather than in its own section, and not buried below the version line,
                    // because a tester handed the job of checking a build has to be able to find it
                    // without being told where it is.
                    Button { showReport = true } label: {
                        Label("Report a problem", systemImage: "exclamationmark.bubble")
                    }
                }

                // Internal builds only (`InternalBuild`), and last in the list so it is out of the
                // way of anything a reader of the app would want. It is here rather than in a
                // hidden gesture because a tester has to be able to find it without being told.
                if InternalBuild.isInternal {
                    Section {
                        NavigationLink { AdhanTestView() } label: {
                            Label("Test the adhan", systemImage: "stopwatch")
                        }
                    } header: {
                        Text("Internal testing")
                    } footer: {
                        // One literal, not three joined with `+`. Concatenated string literals in a
                        // Text are an overload-resolution problem that multiplies across a body
                        // this size, and three of them here were enough to fail CI with "the
                        // compiler is unable to type-check this expression in reasonable time".
                        Text("Fires the adhan on a countdown instead of at a prayer time, so the full recitation, the once-only playback and the Fajr line can be confirmed on a locked, silenced phone. Not present in App Store builds.")
                    }
                }

                Section {
                    Text("Rahmah \(appVersion) · Made with care")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("More")
            .scrollContentBackground(.hidden)
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .alert("Alarms are turned off for Rahmah", isPresented: $alarmPermissionDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("iOS needs permission before Rahmah can set a prayer-time alarm. You can allow it in Settings \u{203A} Rahmah. Prayer notifications are unaffected.")
            }
            .confirmationDialog("Delete all prayer logs?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete history", role: .destructive) {
                    model.journal?.deleteAllLogs()
                    Haptics.warning()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently removes your logged prayers from this device. Your reflections are kept.")
            }
            .sheet(isPresented: $showMethodSheet) {
                MethodLocationSheet()
            }
            .sheet(isPresented: $showFamilyGate) {
                ParentGateView { FamilySettingsView() }
            }
            .sheet(isPresented: $showReport) {
                // No surah, ayah or typesetting: an app-wide report carries only the build. The
                // Quran reader's own report fills those in, because only it knows them.
                ReportProblemSheet(
                    context: ProblemReport.Context(
                        area: .app,
                        reason: .somethingElse,
                        appVersion: ReportDestination.appVersion,
                        appBuild: ReportDestination.appBuild,
                        systemVersion: ReportDestination.systemVersion,
                        deviceModel: ReportDestination.deviceModel,
                        locale: ReportDestination.locale
                    )
                )
            }
        }
    }

    private func settingRow(_ symbol: String, _ title: LocalizedStringKey, value: String) -> some View {
        HStack {
            Label(title, systemImage: symbol)
            Spacer()
            Text(value).foregroundStyle(NiyyahColor.textSecondary).font(NiyyahFont.callout)
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    /// Text-only for now — there's no public App Store/TestFlight link yet to include. Update this
    /// once one exists rather than shipping a placeholder URL that would break.
    private var shareMessage: String {
        String(localized: "Try Rahmah — a calm, private prayer companion. No ads, no account, nothing tracked.")
    }
}

#Preview {
    MoreView()
        .environment(AppModel.preview)
        .modelContainer(for: [PrayerLog.self, ReflectionEntry.self], inMemory: true)
}
