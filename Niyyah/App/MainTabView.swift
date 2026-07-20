import SwiftUI

/// The four-tab spine: Today, Qibla, Journey, More. Prayer Focus is a full-screen cover (not a tab)
/// so it can be launched from a widget, an App Intent, or a button and always feels like a distinct,
/// calm mode.
struct MainTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        TabView(selection: $model.selectedTab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.horizon") }
                .tag(AppTab.today)

            QiblaView()
                .tabItem { Label("Qibla", systemImage: "safari") }
                .tag(AppTab.qibla)

            JourneyView()
                .tabItem { Label("Journey", systemImage: "book.pages") }
                .tag(AppTab.journey)

            MoreView()
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
                .tag(AppTab.more)
        }
        .fullScreenCover(isPresented: $model.shouldStartFocus) {
            PrayerFocusView()
        }
        .onChange(of: model.settings.revision) {
            Task { await model.settingsDidChange() }
        }
    }
}
