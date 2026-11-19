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
    private var todayFooter: LocalizedStringKey {
        athanAudioAvailable
            ? "Live Activity only refreshes when you open Rahmah. The full athan plays while the app is open; otherwise you'll hear a short one through the notification."
            : "Live Activity only refreshes when you open Rahmah."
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
                            Label("Play the athan", systemImage: "speaker.wave.2")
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
                Section {
                    Toggle(isOn: $settings.prayerIntelligencePreferences.isEnabled) {
                        Label("Nearby prayer spaces", systemImage: "location.magnifyingglass")
                    }
                } footer: {
                    Text("Shows a card on Today that can find mosques and prayer rooms around you, with how long they take to walk to. Nothing is searched until you ask.")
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
