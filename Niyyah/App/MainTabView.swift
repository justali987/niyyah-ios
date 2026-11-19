import SwiftUI

/// The five-tab spine: Today, Qibla, Quran, Journey, More. Prayer Focus is a full-screen cover (not a
/// tab) so it can be launched from a widget, an App Intent, or a button and always feels like a
/// distinct, calm mode.
///
/// Each tab's label and glyph come from `AppTab` rather than being written here. Inline, Quran and
/// Journey both ended up as `book.pages` and stayed that way through review and a shipped build,
/// because a duplicated glyph is perfectly valid SwiftUI and nothing anywhere was comparing them.
/// On the enum they sit in one list that `AppTabTests` checks for collisions.
struct MainTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        TabView(selection: $model.selectedTab) {
            TodayView()
                .tabItem { Label(AppTab.today.title, systemImage: AppTab.today.systemImage) }
                .tag(AppTab.today)

            QiblaView()
                .tabItem { Label(AppTab.qibla.title, systemImage: AppTab.qibla.systemImage) }
                .tag(AppTab.qibla)

            // Its own tab rather than a row buried at the bottom of Journey: it's the largest feature
            // in the app and the one people open directly. Needs its own NavigationStack here, since
            // it previously relied on Journey's.
            NavigationStack {
                QuranView()
            }
            .tabItem { Label(AppTab.quran.title, systemImage: AppTab.quran.systemImage) }
            .tag(AppTab.quran)

            JourneyView()
                .tabItem { Label(AppTab.journey.title, systemImage: AppTab.journey.systemImage) }
                .tag(AppTab.journey)

            MoreView()
                .tabItem { Label(AppTab.more.title, systemImage: AppTab.more.systemImage) }
                .tag(AppTab.more)
        }
        .fullScreenCover(isPresented: $model.shouldStartFocus) {
            PrayerFocusView()
        }
        .onChange(of: model.settings.revision) {
            Task { await model.settingsDidChange() }
        }
        .background(AthanTicker())
    }
}

/// Invisible per-second tick, alive for as long as the main tab experience is on screen, that checks
/// whether it's time to play the adhan (see `AthanPlayer`'s doc comment for why this must be foreground
/// -driven rather than notification-driven). Kept as its own view — rather than folding into an
/// existing tab — so it runs regardless of which tab is selected.
private struct AthanTicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Color.clear
                .onChange(of: context.date, initial: true) { _, now in
                    // Prayer Focus is a deliberately quiet mode; only let the athan interrupt it if the
                    // user explicitly opted in (`playAthanDuringFocus`, off by default — see its doc
                    // comment in AppPreferences.swift).
                    let duringFocusOK = !model.shouldStartFocus || model.settings.playAthanDuringFocus
                    model.athan.syncPlayback(
                        enabled: model.settings.athanEnabled && duringFocusOK,
                        voice: model.settings.athanVoice,
                        timetable: model.prayerTimes.todayTimetable,
                        timeZone: model.settings.effectiveLocation.timeZone,
                        now: now
                    )
                }
        }
    }
}
