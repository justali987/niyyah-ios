import SwiftUI
import SwiftData

/// Tab 1. Everything useful within a second of opening: date + location, the live next-prayer hero,
/// a discreet Prepare card, and the day's timeline with one-tap logging. Composed from small,
/// independently-previewable pieces.
struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var activeSheet: TodaySheet?

    private var settings: SettingsStore { model.settings }
    private var provider: PrayerTimesProvider { model.prayerTimes }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    TodayHeader(
                        location: settings.effectiveLocation,
                        isTravelling: settings.isTravelling,
                        locale: settings.locale,
                        onTapLocation: { activeSheet = .methodLocation }
                    )

                    if model.athan.isPlaying {
                        athanPlayingBanner
                    }

                    NextPrayerHero(
                        snapshotAt: { provider.snapshot(at: $0) },
                        timeZone: settings.effectiveLocation.timeZone,
                        locale: settings.locale
                    )

                    if usingPlaceholderLocation {
                        setLocationCard
                    }

                    if settings.prepareCardEnabled {
                        PrepareCard(
                            snapshotAt: { provider.snapshot(at: $0) },
                            timeZone: settings.effectiveLocation.timeZone,
                            onStartFocus: { model.shouldStartFocus = true }
                        )
                    }

                    NiyyahSection(title: "Today's prayers") {
                        // A minute tick keeps the "Now" highlight and past/upcoming styling current.
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            PrayerTimelineCard(
                                timetable: provider.todayTimetable,
                                timeZone: settings.effectiveLocation.timeZone,
                                locale: settings.locale,
                                now: context.date,
                                trackingEnabled: settings.trackingEnabled,
                                onSelect: { activeSheet = .log($0) },
                                onQuickLog: quickLog
                            )
                        }
                    }

                    if settings.hadithOfDayEnabled {
                        NiyyahSection(title: "Hadith of the day") {
                            HadithCard(hadith: HadithLibrary.ofTheDay(for: Date()))
                        }
                    }

                    if !settings.trackingEnabled {
                        trackingOffNote
                    }
                }
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.md)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .refreshable {
                model.location.startIfAuthorized()
                provider.refresh()
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .methodLocation:
                MethodLocationSheet()
            case .log(let prayer):
                LogPrayerSheet(prayer: prayer, prayerDate: provider.todayTimetable.time(for: prayer))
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
                Text("Playing the athan").font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textPrimary)
                Spacer()
                Button("Stop") { model.athan.stop() }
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

    private func quickLog(_ prayer: Prayer) {
        let time = provider.todayTimetable.time(for: prayer)
        model.journal?.log(
            prayer,
            prayerDate: time,
            status: .onTime,
            travelling: settings.isTravelling
        )
        Haptics.success()
    }
}

private enum TodaySheet: Identifiable, Equatable {
    case methodLocation
    case log(Prayer)

    var id: String {
        switch self {
        case .methodLocation: "methodLocation"
        case .log(let prayer): "log-\(prayer.rawValue)"
        }
    }
}

#Preview {
    TodayView()
        .environment(AppModel.preview)
        .modelContainer(for: [PrayerLog.self, ReflectionEntry.self], inMemory: true)
}
