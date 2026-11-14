import SwiftUI
import AVFoundation

/// The mushaf as one swipeable volume. The tapped surah opens, and swiping moves between all 114 —
/// right-to-left, the direction a printed mushaf turns.
///
/// A paging `TabView` rather than a drag gesture bolted onto the list: the reader scrolls
/// vertically, and a custom horizontal gesture would spend its life fighting that scroll for the
/// same touches. Each page is its own `SurahPage` owning its own fetch and its own audio, which is
/// also what makes swiping away from a playing ayah stop it.
struct SurahReaderView: View {
    let surahNumber: Int

    @Environment(AppModel.self) private var model
    @State private var current: Int
    @State private var names: [Int: String] = [:]
    @State private var showingDisplayOptions = false

    init(surahNumber: Int) {
        self.surahNumber = surahNumber
        _current = State(initialValue: surahNumber)
    }

    var body: some View {
        TabView(selection: $current) {
            ForEach(1...114, id: \.self) { number in
                SurahPage(surahNumber: number)
                    .tag(number)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        // The pager itself is right-to-left, which is what makes the swipe match the page turn of a
        // printed mushaf instead of running backwards through it.
        .environment(\.layoutDirection, .rightToLeft)
        .navigationTitle(names[current] ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingDisplayOptions = true
                } label: {
                    Image(systemName: "textformat.size")
                }
                .accessibilityLabel(Text("Reading options"))
            }
        }
        .sheet(isPresented: $showingDisplayOptions) {
            QuranDisplayOptionsSheet()
                // `.large` stays available because the sample line grows with the slider and the
                // sheet should be able to show it rather than clipping at the biggest sizes.
                .presentationDetents([.height(460), .large])
                .presentationDragIndicator(.visible)
        }
        .task { await loadNames() }
    }

    /// Surah names for the title bar, so it keeps up as you swipe rather than going blank until each
    /// page's own fetch lands. `QuranService` caches the list in memory for the session, so after the
    /// surah list screen this costs nothing; it only really fetches on a cold launch straight into a
    /// reader. Failure is silent on purpose — an empty title is not worth an error over.
    private func loadNames() async {
        guard names.isEmpty, let list = try? await QuranService.shared.surahList() else { return }
        names = Dictionary(uniqueKeysWithValues: list.map { ($0.number, $0.englishName) })
    }
}

/// One surah: Arabic text, an English translation per ayah, and a tap-to-play recitation (Mishary
/// Alafasy). Deliberately left at the default `AVAudioSession` category (respects the silent switch,
/// unlike the athan) — a Quran recitation isn't a time-sensitive alert the way a call to prayer is.
///
/// Presentation (text size, script, whether the translation shows) lives in `QuranPreferences` so it
/// survives closing the app — someone who needs large type needs it every time, not once.
private struct SurahPage: View {
    let surahNumber: Int

    @Environment(AppModel.self) private var model

    @State private var detail: SurahDetail?
    @State private var errorMessage: String?
    @State private var player: AVPlayer?
    @State private var playingAyahID: Int?
    /// Set when someone taps play while the call to prayer is sounding. Not an error state, which
    /// is why it does not go through `errorMessage`: nothing has gone wrong and there is nothing to
    /// retry — the answer is simply "in a moment".
    @State private var athanIsCalling = false

    /// True while a script change is refetching. Without a visible sign, switching script over a slow
    /// connection looks like a toggle that did nothing — the old text simply stays on screen.
    @State private var isReloading = false

    /// The size under the user's fingers mid-pinch, and the stored size the pinch started from.
    /// Both `nil` when nobody is pinching, which is also what makes `scale` fall back to the
    /// committed preference.
    @State private var livePinchScale: Double?
    @State private var pinchAnchor: Double?

    private var prefs: QuranPreferences { model.settings.quranPreferences }

    /// What the page renders at: the live pinch if there is one, otherwise what was saved.
    private var scale: Double { livePinchScale ?? prefs.fontScale }

    /// Pinch the mushaf to resize it, committing once the fingers lift.
    ///
    /// `simultaneousGesture`, never `gesture`. This reader is a vertically scrolling `List` living
    /// inside a horizontally paging `TabView`, and an exclusive gesture attached here would claim
    /// the touch sequence and break both — scrolling down the surah and swiping to the next one.
    /// A pinch is two-fingered, so in practice it never has to compete with either.
    ///
    /// The scale is held in `@State` during the drag and written to `SettingsStore` only on
    /// release, for the reason the options sheet's slider already records: every write re-encodes
    /// the settings JSON and reloads every widget timeline. Acceptable once; absurd sixty times a
    /// second. `QuranPreferences`' static size helpers exist precisely so a scale that is not yet
    /// the stored one can still be rendered.
    ///
    /// Clamped to the same range as the slider, so the two controls cannot disagree about how large
    /// the text is allowed to get.
    private var zoom: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let base = pinchAnchor ?? prefs.fontScale
                pinchAnchor = base
                livePinchScale = min(
                    QuranPreferences.maximumFontScale,
                    max(QuranPreferences.minimumFontScale, base * value.magnification)
                )
            }
            .onEnded { _ in
                if let committed = livePinchScale {
                    model.settings.quranPreferences.fontScale = committed
                }
                pinchAnchor = nil
                livePinchScale = nil
            }
    }

    var body: some View {
        Group {
            if let detail {
                reader(detail)
            } else if let errorMessage {
                retryState(errorMessage)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .top) {
            // The refetch indicator moved here from the navigation bar: the bar belongs to the
            // pager now, and this state belongs to a single page.
            if isReloading, detail != nil {
                ProgressView()
                    .padding(9)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.top, 6)
            }
        }
        // Keyed on the script too: changing it has to refetch, because the Arabic comes from a
        // different source per script.
        .task(id: reloadKey) { await load() }
        .onDisappear { stop() }
        .alert("It’s athan time", isPresented: $athanIsCalling) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The call to prayer is sounding. The recitation will be here when it finishes.")
        }
    }

    /// Changing either the surah or the script invalidates what's on screen.
    private var reloadKey: String { "\(surahNumber)-\(prefs.script.rawValue)" }

    /// Names whichever sources are actually on screen — the translator drops out when the
    /// translation is hidden, because crediting something the reader cannot see is just noise.
    private var sourceLine: LocalizedStringKey {
        prefs.showTranslation
            ? "Translation: Saheeh International · Recitation: Mishary Rashid Alafasy"
            : "Recitation: Mishary Rashid Alafasy"
    }

    private func reader(_ detail: SurahDetail) -> some View {
        List {
            Section {
                VStack(spacing: 4) {
                    Text(detail.arabicName)
                        .font(.system(size: QuranPreferences.surahTitleSize(for: scale), weight: .medium))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .environment(\.layoutDirection, .rightToLeft)
                    Text(detail.englishNameTranslation)
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            // The IndoPak source can be unreachable, in which case a complete Uthmani surah is
            // shown instead. Saying so matters: silently rendering a different script than the one
            // selected is indistinguishable from a toggle that does nothing.
            if detail.scriptShown != prefs.script {
                HStack(alignment: .top, spacing: Spacing.xs) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 13))
                        .foregroundStyle(NiyyahColor.warning)
                    Text("Showing the Uthmani script — the IndoPak text couldn't be loaded. Pull to refresh, or check your connection.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // English prose, so it keeps its own direction inside the mirrored list.
                .environment(\.layoutDirection, .leftToRight)
                .listRowBackground(Color.clear)
            }

            ForEach(detail.ayahs) { ayah in
                Button {
                    toggle(ayah)
                } label: {
                    // The whole row runs right-to-left, like the mushaf: the play control sits on
                    // the right where the reading starts, the ayah number on the left.
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        HStack(alignment: .top) {
                            Image(systemName: playingAyahID == ayah.id ? "pause.circle.fill" : "play.circle")
                                .foregroundStyle(NiyyahColor.accent)
                            Spacer(minLength: Spacing.xs)
                            Text("\(ayah.id)")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textTertiary)
                        }
                        // `.leading`, not `.trailing`: inside a right-to-left layout leading *is*
                        // the right edge, and writing `.trailing` here would push the Arabic left.
                        Text(ayah.arabic)
                            // `detail.scriptShown`, not `prefs.script`. When quran.com is
                            // unavailable the IndoPak request falls back to Uthmani *text*
                            // (QuranService.surahDetail), and Uthmani text set in an IndoPak face
                            // misplaces marks exactly as the system font did. The font has to
                            // follow the words that are actually on screen.
                            .font(QuranFont.arabic(detail.scriptShown, size: QuranPreferences.arabicSize(for: scale)))
                            .lineSpacing(QuranPreferences.arabicLineSpacing(for: scale))
                            .foregroundStyle(NiyyahColor.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)

                        // The English translation is forced back to left-to-right. Mirroring the
                        // layout should move the furniture around the text, not set English ragged
                        // from the wrong edge.
                        if prefs.showTranslation {
                            Text(ayah.translation)
                                .font(.system(size: QuranPreferences.translationSize(for: scale)))
                                .foregroundStyle(NiyyahColor.textSecondary)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .leftToRight)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(NiyyahColor.surface)
            }

            // Attribution at the point of use, not only on the Credits screen. alquran.cloud's terms
            // ask that a republished translation name its translator, and a reader comparing a
            // rendering against a printed copy needs to know which rendering this is.
            Section {
                Text(sourceLine)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.clear)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .scrollContentBackground(.hidden)
        // Makes the fallback notice above actionable: a failed IndoPak fetch isn't cached, so a
        // refresh genuinely retries it rather than re-serving the same degraded result.
        .refreshable { await load() }
        // The size control people reach for first. The slider in the options sheet stays, as the
        // precise way to land on a size and the only one available to anyone who cannot pinch.
        .simultaneousGesture(zoom)
    }

    private func retryState(_ message: String) -> some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "wifi.slash").font(.system(size: 32)).foregroundStyle(NiyyahColor.textTertiary)
            Text(message).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).multilineTextAlignment(.center)
            Button("Try again") { Task { await load() } }
                .buttonStyle(SecondaryButtonStyle())
        }
        .padding(Spacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load() async {
        errorMessage = nil
        isReloading = true
        defer { isReloading = false }
        do {
            detail = try await QuranService.shared.surahDetail(number: surahNumber, script: prefs.script)
        } catch {
            errorMessage = String(localized: "Couldn't load this surah. Check your connection and try again.")
        }
    }

    private func toggle(_ ayah: AyahDisplay) {
        // The athan takes precedence over everything else this app can make a sound about, and two
        // voices reciting over each other is worse than either alone. Checked on the way in rather
        // than by hiding the button: a greyed-out play control explains nothing, and the reason is
        // the one piece of information worth giving.
        if model.athan.isSoundingAthan {
            athanIsCalling = true
            Haptics.light()
            return
        }
        if playingAyahID == ayah.id {
            stop()
            return
        }
        guard let url = ayah.audioURL else { return }
        stop()
        let newPlayer = AVPlayer(url: url)
        player = newPlayer
        playingAyahID = ayah.id
        newPlayer.play()
        // Reset the play/pause icon once the recitation ends. A `.task` tied to the view's lifecycle
        // (rather than a NotificationCenter closure capturing @State directly) keeps this on the
        // structured-concurrency side of Swift 6's isolation checking.
        Task {
            for await _ in NotificationCenter.default.notifications(named: .AVPlayerItemDidPlayToEndTime, object: newPlayer.currentItem) {
                if playingAyahID == ayah.id { playingAyahID = nil }
                break
            }
        }
    }

    private func stop() {
        player?.pause()
        player = nil
        playingAyahID = nil
    }
}

/// Text size, script and translation visibility, with a live sample so the effect of each control is
/// visible without dismissing the sheet — which matters most to the people who need this screen, who
/// should not have to guess and re-open.
private struct QuranDisplayOptionsSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// The scale currently under the user's thumb. Kept local because every write to `SettingsStore`
    /// re-encodes the settings JSON and reloads every widget timeline — fine for a toggle, wrong for
    /// a slider, which would do it dozens of times per drag. Committed once the drag ends.
    @State private var draftScale: Double = 1.0

    var body: some View {
        @Bindable var settings = model.settings
        let prefs = settings.quranPreferences

        NavigationStack {
            List {
                Section("Sample") {
                    Text(prefs.script.sampleLine)
                        .font(QuranFont.arabic(prefs.script, size: QuranPreferences.arabicSize(for: draftScale)))
                        .lineSpacing(QuranPreferences.arabicLineSpacing(for: draftScale))
                        .foregroundStyle(NiyyahColor.textPrimary)
                        // `.leading` inside the right-to-left environment below — the same rule
                        // the reader's ayah rows follow. This sheet previews the reader, so it was
                        // the one place the mismatch was visible side by side.
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, .rightToLeft)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Section("Text size") {
                    HStack(spacing: Spacing.sm) {
                        Text(verbatim: "A").font(.system(size: 13)).foregroundStyle(NiyyahColor.textTertiary)
                        Slider(
                            value: $draftScale,
                            in: QuranPreferences.minimumFontScale...QuranPreferences.maximumFontScale,
                            // Reaches through `model` rather than the local `@Bindable` wrapper: a
                            // property-wrapper local captured by an escaping closure is a needless
                            // thing to ask the compiler to reason about.
                            onEditingChanged: { isEditing in
                                if !isEditing { model.settings.quranPreferences.fontScale = draftScale }
                            }
                        )
                        .tint(NiyyahColor.accent)
                        Text(verbatim: "A").font(.system(size: 24)).foregroundStyle(NiyyahColor.textTertiary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Text size"))
                    .accessibilityValue(Text(verbatim: "\(Int(draftScale * 100))%"))
                }

                Section {
                    Toggle("Show translation", isOn: $settings.quranPreferences.showTranslation)
                        .tint(NiyyahColor.accent)
                } footer: {
                    Text("Turn this off to read the Arabic alone.")
                }

                Section {
                    Picker("Script", selection: $settings.quranPreferences.script) {
                        ForEach(QuranScript.allCases) { script in
                            Text(script.displayName).tag(script)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Script")
                } footer: {
                    // Both scripts are the same revelation; only the spelling conventions differ.
                    // Said plainly here so choosing one never reads as choosing a different Quran.
                    Text(prefs.script.explanation)
                }
            }
            .scrollContentBackground(.hidden)
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .navigationTitle("Reading options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { draftScale = prefs.fontScale }
        }
    }
}

#Preview {
    NavigationStack { SurahReaderView(surahNumber: 1) }
        .environment(AppModel.preview)
}
