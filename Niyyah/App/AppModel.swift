import SwiftUI
import SwiftData

/// The four primary destinations.
enum AppTab: String, Hashable, CaseIterable {
    case today, qibla, quran, journey, more

    /// The label a tab carries in the tab bar.
    ///
    /// Here rather than inline in `MainTabView` for one reason: it shipped with Quran and Journey
    /// both set to `book.pages`, two tabs a person could not tell apart. Nothing failed, because
    /// nothing was looking — a duplicated glyph is valid SwiftUI. Declared on the enum, every tab's
    /// icon sits in one list where a test can check them against each other, so the next duplicate
    /// is caught before anyone has to notice it on a device.
    var title: String {
        switch self {
        case .today: "Today"
        case .qibla: "Qibla"
        case .quran: "Quran"
        case .journey: "Journey"
        case .more: "More"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "sun.horizon"
        case .qibla: "safari"

        // The mushaf. Journey deliberately does not share this.
        case .quran: "book.pages"

        // `calendar` rather than a chart: this tab is "This week", "Your rhythm" and "Seasons", and
        // its own copy promises "gentle patterns, never a scoreboard" — an upward-trending line
        // would contradict that in the first glyph a person sees. A moon was the other candidate
        // and was rejected because `moon.circle` means Prayer Focus everywhere else, including the
        // Shortcuts tile.
        case .journey: "calendar"

        case .more: "ellipsis.circle"
        }
    }
}

/// Composition root: owns the stores and services and wires them together. Injected into the SwiftUI
/// environment once, at the top of the app. `@MainActor` observable so views react to it.
@MainActor
@Observable
final class AppModel {
    let settings = SettingsStore()
    let location = LocationService()
    let heading = HeadingService()
    let notifications = NotificationScheduler()
    let liveActivity = PrayerLiveActivityController()
    let athan = AthanPlayer()
    let citySearch = CitySearchService()
    /// Today's watched-minutes ledger for the Family section (App Group UserDefaults, not SwiftData —
    /// see its doc comment).
    let familyWatch = FamilyWatchTracker()
    /// One stable instance for the same reason `athan` is: it wraps an AVFoundation object that
    /// shouldn't be recreated per-view.
    let clipNarrator = ClipNarrator()
    let prayerTimes: PrayerTimesProvider

    /// One nearby-prayer-space search, shared by Today's summary card and the full Prayer Assistant.
    ///
    /// Lives here rather than as `@State` on either screen so that a search happens once. Two
    /// instances would mean tapping "Find places nearby" on Today and then opening Prayer Assistant
    /// fires a second Overpass call for the same question, from the same spot, seconds apart — which
    /// is both wasteful and exactly the kind of traffic a free public API throttles.
    ///
    /// Holding it does nothing on its own. Nothing here searches on launch, on appear, on foreground
    /// or on a timer; the model sits `.idle` until somebody presses a button, and the result then
    /// stays for the session so moving between the two screens costs nothing.
    let nearbyPrayerSpaces = NearbyPrayerSpacesModel()

    /// Set once the SwiftData context exists (in `bootstrap`).
    private(set) var journal: JournalStore?

    // Navigation / cross-surface intents (from widgets & App Intents).
    var selectedTab: AppTab = .today
    var pendingLogPrayer: Prayer?
    var shouldStartFocus = false

    @ObservationIgnored private var didBootstrap = false

    init() {
        prayerTimes = PrayerTimesProvider(settings: settings)
        Self.connectNearbyFeature(settings: settings, model: nearbyPrayerSpaces)

        // When a fresh GPS fix resolves, adopt it as home (unless travelling) and refresh everything.
        location.onResolvedSnapshot = { [weak self] snapshot in
            guard let self else { return }
            if self.settings.travel == nil {
                self.settings.setHome(snapshot)
                self.prayerTimes.refresh()
                Task {
                    await self.rescheduleNotifications()
                    await self.refreshLiveActivity()
                }
            }
        }
    }

    /// Makes the "Nearby prayer spaces" setting govern the nearby model: it is consulted before every
    /// search and position read, and flipping it off clears what the model holds at that moment.
    /// Static and taking both objects so a test can exercise exactly what the app runs.
    static func connectNearbyFeature(settings: SettingsStore, model: NearbyPrayerSpacesModel) {
        model.isFeatureEnabled = { [unowned settings] in settings.prayerIntelligencePreferences.isEnabled }
        settings.onPrayerIntelligenceEnabledChange = { [unowned model] isEnabled in
            model.featureEnabledChanged(to: isEnabled)
        }
    }

    /// Called once from the root view's `.task`, after the model container is available.
    func bootstrap(context: ModelContext) async {
        guard !didBootstrap else { return }
        didBootstrap = true

        journal = JournalStore(context: context, timeZone: settings.effectiveLocation.timeZone)
        Haptics.isEnabled = settings.hapticsEnabled

        location.startIfAuthorized()
        prayerTimes.refresh()
        await rescheduleNotifications()
        await refreshLiveActivity()
        consumePendingCommand()
        topUpAyahWidget()
    }

    /// Refresh derived state when the app returns to the foreground (times roll over, a travel
    /// window may have started/ended, permissions may have changed in Settings). This is also the
    /// only point at which the Live Activity can flip to the *following* prayer once the current one's
    /// time has passed — see `PrayerLiveActivityController`'s doc comment for why (no push server).
    func onForeground() async {
        location.startIfAuthorized()
        prayerTimes.refresh()
        consumePendingCommand()
        // Coming back to the app is when someone has most likely moved. Separate from the Home fix
        // above: this reads the isolated device position and can only drop nearby results.
        Task {
            await nearbyPrayerSpaces.revalidate(position: { try await self.location.currentFix() })
        }
        await rescheduleNotifications()
        await refreshLiveActivity()
        topUpAyahWidget()
    }

    /// Keeps the hourly-ayah widget's cache stocked. Owned here because it is the app's job:
    /// the widget extension never fetches anything. See `AyahWidgetContent`.
    private let ayahWidget = AyahWidgetContent()

    /// Tops up the ayah cache a few at a time.
    ///
    /// Not awaited by its callers. It is network work for a widget that may not even be
    /// installed, and nothing on screen depends on it — making launch or foreground wait on a
    /// remote service would be the wrong trade in an app whose whole point is that prayer
    /// times are computed on the device.
    func topUpAyahWidget() {
        Task { await ayahWidget.topUp() }
    }

    func rescheduleNotifications() async {
        await notifications.reschedule(
            context: settings.context,
            athanEnabled: settings.athanEnabled,
            athanVoice: settings.athanVoice,
            fullAdhanAlarmEnabled: settings.fullAdhanAlarmEnabled
        )
    }

    func refreshLiveActivity() async {
        await liveActivity.refresh(context: settings.context, enabled: settings.liveActivityEnabled)
    }

    /// Called whenever a setting that affects times/notifications changes (observed via
    /// `settings.revision`): recompute today's timetable and re-plan notifications.
    func settingsDidChange() async {
        prayerTimes.refresh()
        await rescheduleNotifications()
        await refreshLiveActivity()
    }

    // MARK: - Deep links (widgets)

    func handleURL(_ url: URL) {
        guard url.scheme == "niyyah" else { return }
        switch url.host {
        case "today": selectedTab = .today
        case "qibla": selectedTab = .qibla
        // The Ayah widget deep-links here. While the Quran tab is withheld
        // (`FeatureFlags.quranTab`) there is no such tab to select, so fall back to Today rather
        // than set `selectedTab` to a tag the TabView no longer renders.
        case "quran": selectedTab = FeatureFlags.quranTab ? .quran : .today
        case "journey": selectedTab = .journey
        case "focus": shouldStartFocus = true
        case "log":
            selectedTab = .today
            if let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "prayer" })?.value,
               let prayer = Prayer(rawValue: value) {
                pendingLogPrayer = prayer
            }
        default:
            break
        }
    }

    // MARK: - Pending commands (App Intents that opened the app)

    private func consumePendingCommand() {
        let defaults = UserDefaults(suiteName: AppGroup.identifier) ?? .standard
        guard let command = defaults.string(forKey: PendingCommand.key) else { return }
        defaults.removeObject(forKey: PendingCommand.key)
        switch command {
        case PendingCommand.startFocus:
            shouldStartFocus = true
        default:
            if command.hasPrefix(PendingCommand.logPrefix),
               let prayer = Prayer(rawValue: String(command.dropFirst(PendingCommand.logPrefix.count))) {
                selectedTab = .today
                pendingLogPrayer = prayer
            }
        }
    }
}

/// Keys App Intents use to hand a command to the app across the process boundary.
enum PendingCommand {
    static let key = "niyyah.pendingCommand"
    static let startFocus = "startFocus"
    static let logPrefix = "log."
}

extension AppModel {
    /// A fully-populated model for previews (Dubai home, onboarding complete).
    @MainActor
    static var preview: AppModel {
        let model = AppModel()
        model.settings.home = .placeholder
        model.settings.onboardingCompleted = true
        model.prayerTimes.refresh()
        return model
    }
}
