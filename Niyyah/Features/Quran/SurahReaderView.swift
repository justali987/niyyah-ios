import SwiftUI
import AVFoundation
// For UIColor, which the mushaf page's attributed string needs. SwiftUI's Color cannot be an
// NSAttributedString attribute.
import UIKit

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

    /// The pinch in flight, if any. See `QuranZoom` for why nothing reflows while it is set.
    @State private var livePinch: QuranZoom.Pinch?
    /// Every ayah row's frame, so a pinch can tell which ayah the fingers are on.
    @State private var ayahFrames: [Int: CGRect] = [:]
    /// Where to scroll once a committed font size has reflowed the page.
    @State private var reanchor: QuranZoom.Reanchor?

    /// The ayah a tester chose to report, if any. Carries the ayah rather than a flag because the
    /// report is *about* that ayah — its text is what makes the report worth sending.
    @State private var reporting: AyahDisplay?

    /// Names the reader's coordinate space, so the row frames and the gesture's start location are
    /// measured from the same origin. Numbers from two different spaces would pick an ayah a
    /// screen away from the fingers.
    private static let readerSpace = "quranReader"

    private var prefs: QuranPreferences { model.settings.quranPreferences }

    /// What the page is *typeset* at. Deliberately unaffected by a pinch in progress: during the
    /// gesture the page is transformed rather than re-typeset, which is what makes it smooth and
    /// what stops it sliding out from under the fingers. See `QuranZoom`.
    private var scale: Double { prefs.fontScale }

    /// Everything needed to diagnose a rendering defect in one ayah, gathered at the moment it is
    /// reported.
    ///
    /// `detail.scriptShown`, not `prefs.script`, for the font and the script actually rendered — the
    /// reader falls back to Uthmani *text* when the IndoPak source is unreachable, and a report
    /// claiming a defect in IndoPak when Uthmani was on screen would send the diagnosis the wrong
    /// way entirely. Both are carried, because the two differing is itself a finding.
    ///
    /// The resolved point size and line spacing go in as well as the scale, so a collision between
    /// lines can be reproduced at the size it happened rather than at 1.0.
    private func reportContext(for ayah: AyahDisplay, in detail: SurahDetail) -> ProblemReport.Context {
        ProblemReport.Context(
            area: .quranReader,
            reason: .diacriticsWrong,
            surah: detail.number,
            ayah: ayah.id,
            scriptRequested: prefs.script.rawValue,
            scriptShown: detail.scriptShown.rawValue,
            arabic: ayah.arabic,
            fontName: detail.scriptShown.fontName,
            fontSize: Double(QuranPreferences.arabicSize(for: scale)),
            fontScale: scale,
            lineSpacing: Double(QuranPreferences.arabicLineSpacing(for: scale)),
            appVersion: ReportDestination.appVersion,
            appBuild: ReportDestination.appBuild,
            systemVersion: ReportDestination.systemVersion,
            deviceModel: ReportDestination.deviceModel,
            locale: ReportDestination.locale
        )
    }

    /// Pinch the mushaf to resize it, committing once the fingers lift.
    ///
    /// `simultaneousGesture`, never `gesture`. This reader is a vertically scrolling `List` living
    /// inside a horizontally paging `TabView`, and an exclusive gesture attached here would claim
    /// the touch sequence and break both — scrolling down the surah and swiping to the next one.
    /// A pinch is two-fingered, so in practice it never has to compete with either.
    ///
    /// The new size is written to `SettingsStore` only on release, for the reason the options
    /// sheet's slider already records: every write re-encodes the settings JSON and reloads every
    /// widget timeline. Acceptable once; absurd sixty times a second.
    ///
    /// During the gesture only `magnification` changes, driving a `scaleEffect` that reflows
    /// nothing. On release the font size commits and the page scrolls back to the ayah the fingers
    /// were on — `scaleEffect` leaves the scroll offset untouched, so the reflow would otherwise
    /// land the reader further up the surah than where it was pinched. Clamped to the slider's
    /// range, so the two controls cannot disagree about how large the text may get.
    private var zoom: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if livePinch == nil {
                    // Captured once, on the first frame. `startAnchor` is the midpoint between the
                    // fingers, already expressed as a unit point in this view, which is precisely
                    // what `scaleEffect` takes — so the page grows about the pinch rather than
                    // about its own centre.
                    livePinch = QuranZoom.Pinch(
                        magnification: 1,
                        anchor: value.startAnchor,
                        ayah: QuranZoom.ayah(at: value.startLocation.y, in: ayahFrames)
                    )
                }
                livePinch?.magnification = QuranZoom.magnification(
                    base: prefs.fontScale,
                    raw: value.magnification
                )
            }
            .onEnded { value in
                let pinched = livePinch
                let committed = QuranZoom.committedScale(
                    base: prefs.fontScale,
                    raw: value.magnification
                )
                // Cleared before the commit so the page is never briefly both re-typeset and
                // still transformed, which would read as a jump at the end of every pinch.
                livePinch = nil
                model.settings.quranPreferences.fontScale = committed

                if let pinched, let ayah = pinched.ayah {
                    reanchor = QuranZoom.Reanchor(ayah: ayah, unitY: pinched.anchor.y)
                }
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
        .alert("It’s adhan time", isPresented: $athanIsCalling) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The call to prayer is sounding. The recitation will be here when it finishes.")
        }
    }

    /// Whether this reader is actually showing a mushaf page.
    ///
    /// The stored preference ANDed with `FeatureFlags.mushafPage`, and every site that used to
    /// read `prefs.mushafMode` now reads this instead. The AND is not belt-and-braces: mushaf mode
    /// shipped to internal TestFlight and was switched on there, so a build that only hid the
    /// toggle would strand those testers on the page the flag exists to withhold, with no control
    /// left to escape it. The preference is deliberately left *stored* rather than reset, so
    /// turning the flag back on restores what each reader had chosen.
    private var mushafMode: Bool { FeatureFlags.mushafPage && prefs.mushafMode }

    /// Which script this page should actually fetch and set. See `QuranScript.rendered` for why a
    /// mushaf page overrides the reader's choice.
    private var requestedScript: QuranScript {
        QuranScript.rendered(preferred: prefs.script, mushafMode: mushafMode)
    }

    /// Changing the surah, the script, or whether this is a mushaf page invalidates what's on
    /// screen — mushaf mode fetches a different edition, not merely a different layout.
    private var reloadKey: String { "\(surahNumber)-\(requestedScript.rawValue)" }

    /// Names whichever sources are actually on screen — the translator drops out when the
    /// translation is hidden, because crediting something the reader cannot see is just noise.
    private var sourceLine: LocalizedStringKey {
        prefs.showTranslation
            ? "Translation: Saheeh International · Recitation: Mishary Rashid Alafasy"
            : "Recitation: Mishary Rashid Alafasy"
    }

    private func reader(_ detail: SurahDetail) -> some View {
        // `ScrollViewReader` exists solely to put the pinched ayah back where it was. See the
        // `.onChange(of: reanchor)` at the foot of this chain.
        ScrollViewReader { proxy in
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

                        // The Basmala belongs here, above the first ayah, the way a mushaf prints
                        // it — not inside ayah 1, which is where the Uthmani edition puts it and
                        // where this reader used to show it. `showsBasmala` is false for Al-Fatiha,
                        // where it is already ayah 1, and for At-Tawbah, which does not open with
                        // it. See `Basmala`.
                        //
                        // Spelled and rendered in the script actually shown, from
                        // `detail.scriptShown` rather than `prefs.script`, so both the orthography
                        // and the face match the ayahs beneath it — including when IndoPak was asked
                        // for and its source was unreachable. At the same size as an ayah, because
                        // it is scripture being read rather than a heading.
                        if detail.showsBasmala {
                            Text(detail.scriptShown.basmala)
                                .font(QuranFont.arabic(
                                    detail.scriptShown,
                                    size: QuranPreferences.arabicSize(for: scale)
                                ))
                                .foregroundStyle(NiyyahColor.textPrimary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .environment(\.layoutDirection, .rightToLeft)
                                .padding(.top, Spacing.sm)
                                .accessibilityLabel("Bismillah ir-Rahman ir-Raheem")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                // The IndoPak source can be unreachable, in which case a complete Uthmani surah is
                // shown instead. Saying so matters: silently rendering a different script than the one
                // selected is indistinguishable from a toggle that does nothing.
                // Compared against `requestedScript`, not `prefs.script`: in mushaf mode the Uthmani
                // text is what was asked for, so showing it is success. Comparing against the
                // reader's stored preference would warn that the IndoPak text had failed to load
                // every single time the mushaf page worked exactly as designed.
                if detail.scriptShown != requestedScript {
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

                // Mushaf mode: the whole surah as one flowing, justified page, ayahs separated by
                // the end-of-ayah rosette rather than by a row boundary. One List row, because the
                // point of the mode is that there are no row boundaries to stop the eye.
                //
                // Playback and the per-ayah report control are absent here, and that is a
                // consequence rather than a choice: both hang off a row, and there are no rows. A
                // reader who wants either turns the mode off, which is why it is a toggle.
                // One List row per block, and that is the performance fix rather than a style
                // choice. A List is lazy, so only the blocks on screen are laid out; a single row
                // holding the whole surah meant TextKit laying out all 56,708 characters of
                // Al-Baqara, justified and right-to-left, before anything could appear. Blocks make
                // that fifteen small layouts spread across scrolling instead of one enormous one.
                if mushafMode {
                    ForEach(
                        MushafText.blocks(
                            surah: detail.number,
                            ayahs: detail.ayahs.map {
                                MushafAyah(ayah: $0.id, arabic: $0.arabic)
                            }
                        )
                    ) { block in
                        JustifiedArabicText(
                            attributed: MushafPageRenderer.block(
                                block.runs,
                                size: QuranPreferences.arabicSize(for: scale),
                                lineSpacing: QuranPreferences.arabicLineSpacing(for: scale),
                                color: UIColor(NiyyahColor.textPrimary)
                            )
                        )
                        .listRowBackground(NiyyahColor.surface)
                    }
                }

                ForEach(mushafMode ? [] : detail.ayahs) { ayah in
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
                    .reportingAyahFrame(ayah.id, in: Self.readerSpace)
                    // Long-press the ayah that looks wrong. A context menu rather than a visible
                    // button: a report control on every ayah would clutter the one screen in the app
                    // that most needs to stay quiet, and this is reached from the place the defect
                    // is, which is what lets the report carry the ayah's own codepoints.
                    .contextMenu {
                        Button {
                            reporting = ayah
                        } label: {
                            Label("Report a problem with this ayah", systemImage: "exclamationmark.bubble")
                        }
                    }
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
            .coordinateSpace(.named(Self.readerSpace))
            // The binding is captured explicitly rather than letting the closure capture `self`.
            // `onPreferenceChange` takes a `@Sendable` closure on current SDKs, and `self` is a view
            // holding a `@MainActor` `AppModel`, so capturing it is a Swift 6 concurrency error. A
            // `Binding` of a `Sendable` value is itself `Sendable`.
            .onPreferenceChange(AyahFramePreference.self) { [frames = $ayahFrames] value in
                frames.wrappedValue = value
            }
            // The whole page is transformed, not re-typeset, for the duration of the pinch. This is the
            // line that makes it smooth: a `scaleEffect` is a GPU transform, where setting the font size
            // per frame re-shapes and re-wraps every visible ayah — far more work now that the Quran is
            // set in Amiri Quran rather than SF Arabic.
            //
            // Anchoring to the pinch's own start point is what keeps the text under the fingers. The
            // glyphs are drawn at the committed size and then scaled, so they go slightly soft during
            // the gesture and snap sharp on release.
            .scaleEffect(livePinch?.magnification ?? 1, anchor: livePinch?.anchor ?? .center)
            .environment(\.layoutDirection, .rightToLeft)
            .scrollContentBackground(.hidden)
            // Makes the fallback notice above actionable: a failed IndoPak fetch isn't cached, so a
            // refresh genuinely retries it rather than re-serving the same degraded result.
            .refreshable { await load() }
            // The size control people reach for first. The slider in the options sheet stays, as the
            // precise way to land on a size and the only one available to anyone who cannot pinch.
            .simultaneousGesture(zoom)
            // The other half of the fix, and the half that is easy to leave out because the gesture
            // already looks right without it. `scaleEffect` never moves the scroll offset, so the
            // moment the committed font size reflows the page the reader is sitting at the offset it
            // had *before* the pinch — showing text from further up the surah than the ayah that was
            // just pinched. This puts that ayah back.
            //
            // Unanimated on purpose: this is a correction of something that should never have moved,
            // and animating it would draw the eye to a jump instead of hiding one.
            .onChange(of: reanchor) { _, target in
                guard let target else { return }
                proxy.scrollTo(target.ayah, anchor: UnitPoint(x: 0.5, y: target.unitY))
                reanchor = nil
            }
            .sheet(item: $reporting) { ayah in
                ReportProblemSheet(context: reportContext(for: ayah, in: detail))
            }
        }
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
            detail = try await QuranService.shared.surahDetail(number: surahNumber, script: requestedScript)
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

    /// What the mushaf toggle says it does, and what it costs.
    ///
    /// **A static function rather than an expression in the body, for a reason worth recording.**
    /// Written inline as three literals plus a ternary adding two more, it compiled locally and
    /// then failed on CI with *"the compiler is unable to type-check this expression in reasonable
    /// time"* — pointing at `body`, not at the line, because the whole view is one expression as
    /// far as the type-checker is concerned. Every `+` between string literals in a `Text` is an
    /// overload-resolution problem (`String`, `LocalizedStringKey`, and the rest), and they
    /// multiply. Pulled out, annotated `String`, the ambiguity is gone.
    ///
    /// Said in full to an IndoPak reader because their script changes on this page and nowhere
    /// else. A substitution they were not told about is indistinguishable from a bug.
    private static func mushafFooter(for script: QuranScript) -> String {
        // One literal each, not concatenated: `String.LocalizationValue` has no `+`, and a key
        // assembled from pieces would not match anything in a strings file either.
        let base = String(localized: "Runs the ayahs together as one justified page, the way a printed mushaf sets them, in the Madani hand. Translation and ayah playback are not available while it is on.")
        guard script == .indopak else { return base }
        let note = String(localized: "The page is set in the Uthmani script, which is the one the Madani hand was drawn for. Your reading stays IndoPak everywhere else.")
        return base + " " + note
    }

    var body: some View {
        @Bindable var settings = model.settings
        let prefs = settings.quranPreferences
        // Same gate as `SurahPage.mushafMode`, repeated because this sheet is a separate view with
        // no access to that one's properties. It reads the stored preference ANDed with the flag so
        // the translation row below is not greyed out on behalf of a mode nothing is showing —
        // which is what a reader with mushaf mode left on from TestFlight would otherwise see.
        let mushafMode = FeatureFlags.mushafPage && prefs.mushafMode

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
                        .disabled(mushafMode)
                } footer: {
                    // Disabled rather than hidden in mushaf mode, and the footer says why. A control
                    // that vanishes reads as a bug; one that is greyed out with a reason reads as a
                    // consequence of something the reader chose.
                    Text(mushafMode
                         ? "Mushaf page has no room for a translation beside the text."
                         : "Turn this off to read the Arabic alone.")
                }

                // Withheld from 1.0 — see `FeatureFlags.mushafPage`. The whole section goes rather
                // than the toggle being disabled: a greyed-out switch is how you say "not right
                // now", and this is "not this version". There is nothing a reader could do to make
                // it available, so offering it greyed out would only prompt the question.
                if FeatureFlags.mushafPage {
                    Section {
                        Toggle("Mushaf page", isOn: $settings.quranPreferences.mushafMode)
                            .tint(NiyyahColor.accent)
                    } footer: {
                        // Says what it costs as well as what it gives. Someone who turns this on and
                        // finds the play buttons gone should have been told first.
                        Text(Self.mushafFooter(for: prefs.script))
                    }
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
