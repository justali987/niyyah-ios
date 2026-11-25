import SwiftUI
import WidgetKit

/// The app's single source of truth for user settings. Owns every preference, persists them to the
/// App Group as JSON, mirrors the widget-relevant subset into `SharedStore`, and reloads widgets on
/// change. `@MainActor` because it's UI-facing observable state; SwiftUI reads it through the
/// environment and binds to it with `@Bindable`.
@MainActor
@Observable
final class SettingsStore {

    // MARK: - Stored, observable settings (bindable from views)

    var prayerPreferences: PrayerPreferences { didSet { commit() } }
    var notificationPreferences: NotificationPreferences { didSet { commit() } }
    /// The user's home/base location (from GPS or a searched city).
    var home: LocationSnapshot? { didSet { commit() } }
    /// A temporary travel override; when set it becomes the effective location everywhere.
    var travel: TravelState? { didSet { commit() } }
    var language: AppLanguage { didSet { applyLanguage(); commit() } }
    var colorSchemePreference: ColorSchemePreference { didSet { commit() } }
    /// Master switch for all prayer logging / pattern analytics. Times + Qibla + reminders keep
    /// working when this is off — "let users disable all tracking".
    var trackingEnabled: Bool { didSet { commit() } }
    var hapticsEnabled: Bool { didSet { Haptics.isEnabled = hapticsEnabled; commit() } }
    var prepareCardEnabled: Bool { didSet { commit() } }
    /// Master switch for the Lock Screen / Dynamic Island Live Activity. Off by default changes
    /// nothing else — times, Qibla, notifications, and the Home/Lock Screen widgets keep working.
    var liveActivityEnabled: Bool { didSet { commit() } }
    var onboardingCompleted: Bool { didSet { commit() } }
    var athanEnabled: Bool { didSet { commit() } }
    /// Which reciter. Committing reschedules nothing on its own — `AppModel` reschedules the
    /// notifications, because the chosen voice is also the sound attached to each one.
    var athanVoice: AthanVoice { didSet { commit() } }
    var adhkarWidgetEnabled: Bool { didSet { commit() } }
    var hadithOfDayEnabled: Bool { didSet { commit() } }
    var playAthanDuringFocus: Bool { didSet { commit() } }
    var fullAdhanAlarmEnabled: Bool { didSet { commit() } }
    /// The Family section's parent-controlled settings (see `FamilyPreferences`). Disabled by
    /// default: the section is invisible until a parent turns it on from More.
    var familyPreferences: FamilyPreferences { didSet { commit() } }
    /// Quran reader presentation — text size, script, translation visibility.
    var quranPreferences: QuranPreferences { didSet { commit() } }
    /// Prayer Intelligence. Off by default; the feature is gated once, at its entry point.
    var prayerIntelligencePreferences: PrayerIntelligencePreferences {
        didSet {
            commit()
            if oldValue.isEnabled != prayerIntelligencePreferences.isEnabled {
                onPrayerIntelligenceEnabledChange?(prayerIntelligencePreferences.isEnabled)
            }
        }
    }

    /// Called synchronously, from the setter, when the Prayer Intelligence switch flips. The switch
    /// lives on the More tab, so whoever holds state for the feature cannot rely on one of its own
    /// screens being alive to notice.
    @ObservationIgnored var onPrayerIntelligenceEnabledChange: ((Bool) -> Void)?

    /// Bumped on every committed change. Views observe this (instead of the ever-changing `context`,
    /// whose `updatedAt` timestamp would fire constantly) to know when to recompute times / reschedule.
    private(set) var revision = 0

    // MARK: - Infrastructure

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let sharedStore: SharedStore
    @ObservationIgnored private var isLoaded = false
    @ObservationIgnored private static let storageKey = "niyyah.settings.v1"

    init(defaults: UserDefaults? = nil) {
        let resolved = defaults ?? UserDefaults(suiteName: AppGroup.identifier) ?? .standard
        self.defaults = resolved
        self.sharedStore = SharedStore(defaults: resolved)

        let loaded = Self.load(from: resolved) ?? .default
        prayerPreferences = loaded.prayer
        notificationPreferences = loaded.notifications
        home = loaded.home
        travel = loaded.travel
        language = loaded.language
        colorSchemePreference = loaded.colorScheme
        trackingEnabled = loaded.trackingEnabled
        hapticsEnabled = loaded.hapticsEnabled
        prepareCardEnabled = loaded.prepareCardEnabled
        liveActivityEnabled = loaded.liveActivityEnabled
        onboardingCompleted = loaded.onboardingCompleted
        athanEnabled = loaded.athanEnabled
        athanVoice = loaded.athanVoice
        adhkarWidgetEnabled = loaded.adhkarWidgetEnabled
        hadithOfDayEnabled = loaded.hadithOfDayEnabled
        playAthanDuringFocus = loaded.playAthanDuringFocus
        fullAdhanAlarmEnabled = loaded.fullAdhanAlarmEnabled
        familyPreferences = loaded.family
        quranPreferences = loaded.quran
        prayerIntelligencePreferences = loaded.prayerIntelligence

        isLoaded = true
        Haptics.isEnabled = hapticsEnabled
        applyLanguage()
        // Make sure the widget has a context to read even on first launch.
        writeSharedContext()
    }

    // MARK: - Derived values

    /// Home, overridden by an active travel location, falling back to the Dubai placeholder so every
    /// surface (and every SwiftUI preview) has usable times before onboarding completes.
    var effectiveLocation: LocationSnapshot {
        travel?.location ?? home ?? .placeholder
    }

    var isTravelling: Bool { travel != nil }

    /// The exact context the engine, widgets and App Intents consume.
    var context: SharedPrayerContext {
        SharedPrayerContext(
            location: effectiveLocation,
            preferences: prayerPreferences,
            notifications: notificationPreferences,
            updatedAt: Date(),
            adhkarWidgetEnabled: adhkarWidgetEnabled
        )
    }

    var locale: Locale { language.locale }
    var resolvedColorScheme: ColorScheme? { colorSchemePreference.colorScheme }
    /// Only forces a direction for the explicit Arabic/English choices; `system` returns nil so the
    /// OS decides. Applied on the root view for immediate RTL.
    var forcedLayoutDirection: LayoutDirection? { language.layoutDirection }

    // MARK: - Mutations that need care

    func setHome(_ snapshot: LocationSnapshot) {
        // Writing an identical snapshot is not free. `home` commits on every set, and a commit
        // re-encodes the settings JSON and calls `WidgetCenter.reloadAllTimelines()`. This is called
        // from every resolved GPS fix, and the app requests a fix on launch and on every return to
        // the foreground — so without this guard, simply opening the app repeatedly spends WidgetKit
        // reload budget on a location that has not moved. That budget is finite per day, and once it
        // is gone the widget stops refreshing until the next window.
        guard snapshot != home || travel != nil else { return }
        home = snapshot
        // Arriving somewhere new as "home" implicitly ends any travel override.
        if travel != nil { travel = nil }
    }

    func startTravel(to snapshot: LocationSnapshot, from start: Date, to end: Date) {
        travel = TravelState(location: snapshot, startDate: start, endDate: end)
    }

    func returnHome() {
        travel = nil
    }

    func toggleNotification(for prayer: Prayer) {
        var prefs = notificationPreferences
        if prefs.enabledPrayers.contains(prayer) {
            prefs.enabledPrayers.remove(prayer)
        } else {
            prefs.enabledPrayers.insert(prayer)
        }
        notificationPreferences = prefs
    }

    // MARK: - Persistence

    private func applyLanguage() {
        Bundle.setAppLanguage(language.languageCode)
    }

    private func commit() {
        guard isLoaded else { return }
        revision += 1
        persist()
        writeSharedContext()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func persist() {
        let snapshot = PersistedSettings(
            prayer: prayerPreferences,
            notifications: notificationPreferences,
            home: home,
            travel: travel,
            language: language,
            colorScheme: colorSchemePreference,
            trackingEnabled: trackingEnabled,
            hapticsEnabled: hapticsEnabled,
            prepareCardEnabled: prepareCardEnabled,
            liveActivityEnabled: liveActivityEnabled,
            onboardingCompleted: onboardingCompleted,
            athanEnabled: athanEnabled,
            athanVoice: athanVoice,
            adhkarWidgetEnabled: adhkarWidgetEnabled,
            hadithOfDayEnabled: hadithOfDayEnabled,
            playAthanDuringFocus: playAthanDuringFocus,
            fullAdhanAlarmEnabled: fullAdhanAlarmEnabled,
            family: familyPreferences,
            quran: quranPreferences,
            prayerIntelligence: prayerIntelligencePreferences
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }

    private func writeSharedContext() {
        sharedStore.writeContext(context)
    }

    private static func load(from defaults: UserDefaults) -> PersistedSettings? {
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(PersistedSettings.self, from: data)
    }
}

extension SettingsStore {
    /// A ready-to-use store for previews with a fixed Dubai home and onboarding complete.
    @MainActor
    static var preview: SettingsStore {
        let store = SettingsStore(defaults: UserDefaults(suiteName: "preview.niyyah") ?? .standard)
        store.home = .placeholder
        store.onboardingCompleted = true
        return store
    }
}
