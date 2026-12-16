import SwiftUI
import SwiftData

/// Tab 1, built to design option **1b — "Today, one glance"**: a countdown dial made from the brand's
/// eight-point star, the five prayers as a compact band beneath it, and a single Prepare card. The
/// screen answers one question — what is the next prayer and how long do I have — and everything else
/// is one tap away.
///
/// Deliberate departures from the earlier layout, all from the handoff:
/// - the countdown never renders as `HH:MM` and ticks per minute, not per second;
/// - Prepare is the only card, rather than competing with a countdown card for the top of the screen;
/// - exactly one prayer is marked as the present one (the band's "next"), instead of a "Now" label and
///   a next-prayer badge disagreeing about which prayer that is;
/// - the Hadith of the Day card moved to Journey — the handoff's Today has no such card, and Journey
///   isn't covered by this design.
struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var activeSheet: TodaySheet?
    @State private var showsNearbyDetail = false

    private var settings: SettingsStore { model.settings }
    private var provider: PrayerTimesProvider { model.prayerTimes }

    /// The app-wide search, shared with Prayer Assistant. Today holds no instance of its own, so a
    /// result found here is the one that screen shows, and neither searches twice.
    private var nearby: NearbyPrayerSpacesModel { model.nearbyPrayerSpaces }

    /// What the movement monitor is running for: restarted when either changes.
    private struct NearbyMonitoring: Equatable {
        let enabled: Bool
        let provenance: SearchProvenance?
    }

    /// The only thing in Today that reaches Overpass, and it runs on a tap.
    ///
    /// Not called from `onAppear`, not from `refreshable`, not from a timer. Today opens several
    /// times a day and a free public API does not deserve a request each time, nor does the battery.
    /// The origin is the phone's own coordinate, exactly as on Prayer Assistant — there is no
    /// fallback to the configured prayer city.
    private func startNearbySearch() {
        Task {
            await nearby.search(
                fix: { try await model.location.nearbySearchFix() },
                service: MusallaPrayerSpaceProvider(),
                routing: MapKitWalkingRouteProvider()
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    TodayHeader(
                        location: settings.effectiveLocation,
                        isTravelling: settings.isTravelling,
                        locale: settings.locale,
                        onTapLocation: { activeSheet = .methodLocation }
                    )

                    if model.athan.isPlaying {
                        athanPlayingBanner
                            .padding(.top, Spacing.md)
                    }

                    CountdownDial(
                        snapshotAt: { provider.snapshot(at: $0) },
                        timeZone: settings.effectiveLocation.timeZone,
                        locale: settings.locale
                    )
                    .padding(.top, 20)

                    // The band and the dial must agree on which prayer is "next", so both derive it
                    // from the same snapshot rather than computing it independently.
                    TimelineView(.everyMinute) { context in
                        PrayerBand(
                            timetable: provider.todayTimetable,
                            timeZone: settings.effectiveLocation.timeZone,
                            locale: settings.locale,
                            nextPrayer: provider.snapshot(at: context.date).next.prayer,
                            now: context.date,
                            onSelect: { activeSheet = .log($0) }
                        )
                    }

                    if usingPlaceholderLocation {
                        setLocationCard.padding(.top, Spacing.lg)
                    }

                    // Prayer Intelligence, summarised. Above Prepare/Remembrance because it answers
                    // a question about the prayer that is coming, and below the dial and band
                    // because those already said which prayer and when — this adds *where*, and
                    // must not repeat them.
                    //
                    // Gated on the one flag the whole feature hangs off. Off, Today renders exactly
                    // as it did before. `FeatureFlags.nearbyPrayerSpaces` is ANDed in so the whole
                    // finder can be withheld from 1.0 without resetting anyone's stored preference
                    // — see that flag for why.
                    if FeatureFlags.nearbyPrayerSpaces && settings.prayerIntelligencePreferences.isEnabled {
                        TimelineView(.everyMinute) { context in
                            let summary = PrayerAssistantSummary(
                                snapshot: provider.snapshot(at: context.date)
                            )
                            let opportunity = nearby.opportunity(for: summary, now: context.date)

                            PrayerOpportunityCard(
                                state: nearby.displayState,
                                expiry: nearby.expiryNotice,
                                authorization: model.location.authorizationStatus,
                                opportunity: opportunity,
                                walkingMinutes: opportunity.facts?.walkingMinutes,
                                onSearch: startNearbySearch,
                                onOpenDetail: { showsNearbyDetail = true },
                                onRequestPermission: { model.location.requestPermissionForNearbySearch() }
                            )
                        }
                        .padding(.top, Spacing.lg)
                    }

                    // One card slot, always occupied. Prepare owns it in the half-hour before a
                    // prayer; the rest of the day a remembrance does, rather than the screen simply
                    // ending. See RemembranceCard for why the empty state was the common case.
                    TimelineView(.everyMinute) { context in
                        if PrepareCard.isShowing(provider.snapshot(at: context.date)) {
                            PrepareCard(
                                snapshotAt: { provider.snapshot(at: $0) },
                                timeZone: settings.effectiveLocation.timeZone,
                                onStartFocus: { model.shouldStartFocus = true }
                            )
                        } else {
                            RemembranceCard(
                                timetable: provider.todayTimetable,
                                onOpenTasbih: { activeSheet = .tasbih },
                                onReadAll: { activeSheet = .adhkar($0) }
                            )
                        }
                    }
                    .padding(.top, 26)

                    if settings.familyPreferences.isEnabled {
                        FamilyCard(
                            statusMessage: familyStatusMessage,
                            onOpen: { activeSheet = .family }
                        )
                        .padding(.top, Spacing.lg)
                    }

                    if !settings.trackingEnabled {
                        trackingOffNote.padding(.top, Spacing.lg)
                    }

                    // Reserves room for the tab bar so the last element always clears it.
                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, Spacing.md)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            // Results on this screen are re-checked against where the phone is, every thirty
            // seconds, for as long as they are held, Today is showing and the feature is on. Without
            // it they would stay up while someone drove away, until the time limit. Switching the
            // feature off restarts this task, which then drops the results and reads no position.
            .task(id: NearbyMonitoring(enabled: FeatureFlags.nearbyPrayerSpaces && settings.prayerIntelligencePreferences.isEnabled,
                                       provenance: nearby.provenance)) {
                await nearby.monitorMovement(position: { try await model.location.currentFix() })
            }
            // Deliberately unchanged: pull-to-refresh refreshes prayer times and the ordinary
            // location flow. It does not search for prayer spaces, because a gesture people make
            // absent-mindedly must not become an Overpass call.
            .refreshable {
                model.location.startIfAuthorized()
                provider.refresh()
            }
            .navigationDestination(isPresented: $showsNearbyDetail) {
                PrayerIntelligenceView()
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .methodLocation:
                MethodLocationSheet()
            case .log(let prayer):
                LogPrayerSheet(prayer: prayer, prayerDate: provider.todayTimetable.time(for: prayer))
            case .family:
                FamilyShelfView()
            case .tasbih:
                NavigationStack { TasbihCounterView() }
            case .adhkar(let category):
                NavigationStack { AdhkarListView(category: category) }
            }
        }
        .onAppear { provider.refresh() }
        .onChange(of: model.pendingLogPrayer) { _, prayer in
            if let prayer {
                activeSheet = .log(prayer)
                model.pendingLogPrayer = nil
            }
        }
    }

    // MARK: - Pieces

    private var usingPlaceholderLocation: Bool {
        settings.home == nil && !settings.isTravelling
    }

    /// Mirrors `FamilyShelfView`'s availability rules so the card can say what a tap will find.
    /// Nil means the shelf is open.
    private var familyStatusMessage: LocalizedStringKey? {
        let prefs = settings.familyPreferences
        if prefs.requirePrayerLogged, settings.trackingEnabled,
           let journal = model.journal, journal.loggedPrayers(forDay: Date()).isEmpty {
            return "Opens once today's prayer is logged."
        }
        if !model.familyWatch.hasTimeLeft(
            limitMinutes: prefs.dailyLimitMinutes,
            timeZone: settings.effectiveLocation.timeZone
        ) {
            return "Screen time is done for today."
        }
        return nil
    }

    private var setLocationCard: some View {
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "location.magnifyingglass")
                    .foregroundStyle(NiyyahColor.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Showing times for Dubai")
                        .font(NiyyahFont.cardTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text("Set your location for accurate times where you are.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
                Spacer(minLength: Spacing.xs)
                Button("Set") { activeSheet = .methodLocation }
                    .buttonStyle(SecondaryButtonStyle())
                    .fixedSize()
            }
        }
    }

    private var athanPlayingBanner: some View {
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "speaker.wave.2.fill").foregroundStyle(NiyyahColor.accent)
                Text("Playing the adhan").font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textPrimary)
                Spacer()
                Button("Stop") { model.athan.silence() }
                    .buttonStyle(SecondaryButtonStyle())
                    .fixedSize()
            }
        }
    }

    private var trackingOffNote: some View {
        Text("Prayer logging is off. You're seeing times and reminders only.")
            .font(NiyyahFont.caption)
            .foregroundStyle(NiyyahColor.textTertiary)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

private enum TodaySheet: Identifiable, Equatable {
    case methodLocation
    case log(Prayer)
    case family
    case tasbih
    case adhkar(DhikrCategory)

    var id: String {
        switch self {
        case .methodLocation: "methodLocation"
        case .log(let prayer): "log-\(prayer.rawValue)"
        case .family: "family"
        case .tasbih: "tasbih"
        case .adhkar(let category): "adhkar-\(category.rawValue)"
        }
    }
}

#Preview {
    TodayView()
        .environment(AppModel.preview)
        .modelContainer(for: [PrayerLog.self, ReflectionEntry.self], inMemory: true)
}
