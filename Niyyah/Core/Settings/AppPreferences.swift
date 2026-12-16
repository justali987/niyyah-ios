import SwiftUI

/// App-level (non-prayer-math) preferences and the travel override, kept app-side because the widget
/// never needs them. `PrayerPreferences` / `NotificationPreferences` live in NiyyahKit; these are the
/// UI-and-lifestyle settings.

/// In-app language override. `system` follows the device; the two explicit choices let a user read
/// Niyyah in Arabic or English regardless of their phone language and demonstrate RTL immediately.
enum AppLanguage: String, CaseIterable, Codable, Sendable, Identifiable {
    case system
    case english
    case arabic

    var id: String { rawValue }

    var displayName: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .english: "English"
        case .arabic: "العربية"
        }
    }

    /// The `.lproj` code to load, or nil to follow the system.
    var languageCode: String? {
        switch self {
        case .system: nil
        case .english: "en"
        case .arabic: "ar"
        }
    }

    var locale: Locale {
        switch self {
        case .system: .current
        case .english: Locale(identifier: "en")
        case .arabic: Locale(identifier: "ar")
        }
    }

    var layoutDirection: LayoutDirection? {
        switch self {
        case .arabic: .rightToLeft
        case .english: .leftToRight
        case .system: nil // follow system
        }
    }
}

enum ColorSchemePreference: String, CaseIterable, Codable, Sendable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var displayName: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// A temporary location override for travel. While present, it becomes the effective location for
/// times, Qibla and widgets. `startDate`/`endDate` are informational (shown on the travel card);
/// "return home" simply clears it.
struct TravelState: Codable, Equatable, Sendable {
    var location: LocationSnapshot
    var startDate: Date
    var endDate: Date
}

/// The single persisted blob for all app settings. Stored as JSON in the App Group so a device build
/// shares it; the shared *prayer context* (a subset the widget needs) is written separately via
/// `SharedStore`.
struct PersistedSettings: Codable, Equatable {
    var prayer: PrayerPreferences
    var notifications: NotificationPreferences
    var home: LocationSnapshot?
    var travel: TravelState?
    var language: AppLanguage
    var colorScheme: ColorSchemePreference
    var trackingEnabled: Bool
    var hapticsEnabled: Bool
    var prepareCardEnabled: Bool
    var liveActivityEnabled: Bool
    var onboardingCompleted: Bool
    /// Plays the full adhan in-app at prayer time when Niyyah is open. Defaults on (unlike the Live
    /// Activity/notifications toggles) because it needs no system permission prompt to enable — it's
    /// just audio playback, gated entirely by the app being foregrounded at the right moment.
    var athanEnabled: Bool
    /// Which commissioned recitation plays, in-app and as the notification sound. See `AthanVoice`.
    ///
    /// A stored value naming a voice this build cannot play is resolved away at the point of use
    /// (`AthanAudio.resolvedVoice`) rather than corrected here, so a choice survives a build that
    /// temporarily ships without that audio and applies again the moment it returns.
    var athanVoice: AthanVoice
    /// Shows adhkar/hadith content on the Home Screen widget (contextually, in place of the plain
    /// countdown) instead of always just the next-prayer countdown. On by default.
    var adhkarWidgetEnabled: Bool
    /// Shows the rotating "hadith of the day" card in the app. On by default.
    var hadithOfDayEnabled: Bool
    /// Whether the athan may still play if a prayer time is hit while an in-app Prayer Focus session
    /// is running. Off by default — Prayer Focus is a deliberately quiet mode (see
    /// `NotificationSettingsView`'s "quiet by design" footer); playing the athan over it by default
    /// would work against that.
    var playAthanDuringFocus: Bool
    /// Raises a system alarm at each prayer time instead of leaving the adhan to a notification
    /// sound. Off by default, and not merely out of caution: it needs its own permission prompt,
    /// it deliberately overrides silent mode and Focus, and it holds the screen until stopped —
    /// none of which anyone should discover by surprise after an update.
    ///
    /// Requires iOS 26 (`AlarmKit`). The stored value is kept on an older device rather than
    /// cleared, so it applies if that phone is later updated; `AdhanAlarmScheduler.isSupported`
    /// decides whether the control is even shown. See `AdhanAlarmPlanner` for why this exists at
    /// all: a notification sound is cut when its banner retracts, and no clip length fixes that.
    var fullAdhanAlarmEnabled: Bool
    /// The Family section's parent-controlled settings. Its own struct (rather than loose fields
    /// here) because it carries several related knobs and its own forward-compatible decoding.
    var family: FamilyPreferences
    /// How the Quran reader presents itself — text size, script, and whether the translation shows.
    var quran: QuranPreferences
    /// Prayer Intelligence. On by default; a stored `false` is preserved. See
    /// `PrayerIntelligencePreferences`.
    var prayerIntelligence: PrayerIntelligencePreferences

    /// Custom decoding so settings JSON persisted before newer fields existed still loads instead of
    /// failing the whole decode (which would silently reset every setting to default — see the
    /// App Group SwiftData `groupContainer` lesson in the README for why "fails closed" is the wrong
    /// default for user data here). Each field added after v1 is decoded with `decodeIfPresent` and
    /// falls back to its fresh-install default when the key is missing.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        prayer = try c.decode(PrayerPreferences.self, forKey: .prayer)
        notifications = try c.decode(NotificationPreferences.self, forKey: .notifications)
        home = try c.decodeIfPresent(LocationSnapshot.self, forKey: .home)
        travel = try c.decodeIfPresent(TravelState.self, forKey: .travel)
        language = try c.decode(AppLanguage.self, forKey: .language)
        colorScheme = try c.decode(ColorSchemePreference.self, forKey: .colorScheme)
        trackingEnabled = try c.decode(Bool.self, forKey: .trackingEnabled)
        hapticsEnabled = try c.decode(Bool.self, forKey: .hapticsEnabled)
        prepareCardEnabled = try c.decode(Bool.self, forKey: .prepareCardEnabled)
        liveActivityEnabled = try c.decode(Bool.self, forKey: .liveActivityEnabled)
        onboardingCompleted = try c.decode(Bool.self, forKey: .onboardingCompleted)
        athanEnabled = try c.decodeIfPresent(Bool.self, forKey: .athanEnabled) ?? true
        athanVoice = try c.decodeIfPresent(AthanVoice.self, forKey: .athanVoice) ?? .default
        adhkarWidgetEnabled = try c.decodeIfPresent(Bool.self, forKey: .adhkarWidgetEnabled) ?? true
        hadithOfDayEnabled = try c.decodeIfPresent(Bool.self, forKey: .hadithOfDayEnabled) ?? true
        playAthanDuringFocus = try c.decodeIfPresent(Bool.self, forKey: .playAthanDuringFocus) ?? false
        fullAdhanAlarmEnabled = try c.decodeIfPresent(Bool.self, forKey: .fullAdhanAlarmEnabled) ?? false
        family = try c.decodeIfPresent(FamilyPreferences.self, forKey: .family) ?? FamilyPreferences()
        quran = try c.decodeIfPresent(QuranPreferences.self, forKey: .quran) ?? QuranPreferences()
        prayerIntelligence = try c.decodeIfPresent(
            PrayerIntelligencePreferences.self, forKey: .prayerIntelligence
        ) ?? PrayerIntelligencePreferences()
    }

    init(
        prayer: PrayerPreferences,
        notifications: NotificationPreferences,
        home: LocationSnapshot?,
        travel: TravelState?,
        language: AppLanguage,
        colorScheme: ColorSchemePreference,
        trackingEnabled: Bool,
        hapticsEnabled: Bool,
        prepareCardEnabled: Bool,
        liveActivityEnabled: Bool,
        onboardingCompleted: Bool,
        athanEnabled: Bool,
        athanVoice: AthanVoice = .default,
        adhkarWidgetEnabled: Bool = true,
        hadithOfDayEnabled: Bool = true,
        playAthanDuringFocus: Bool = false,
        fullAdhanAlarmEnabled: Bool = false,
        family: FamilyPreferences = FamilyPreferences(),
        quran: QuranPreferences = QuranPreferences(),
        prayerIntelligence: PrayerIntelligencePreferences = PrayerIntelligencePreferences()
    ) {
        self.prayer = prayer
        self.notifications = notifications
        self.home = home
        self.travel = travel
        self.language = language
        self.colorScheme = colorScheme
        self.trackingEnabled = trackingEnabled
        self.hapticsEnabled = hapticsEnabled
        self.prepareCardEnabled = prepareCardEnabled
        self.liveActivityEnabled = liveActivityEnabled
        self.onboardingCompleted = onboardingCompleted
        self.athanEnabled = athanEnabled
        self.athanVoice = athanVoice
        self.adhkarWidgetEnabled = adhkarWidgetEnabled
        self.hadithOfDayEnabled = hadithOfDayEnabled
        self.playAthanDuringFocus = playAthanDuringFocus
        self.fullAdhanAlarmEnabled = fullAdhanAlarmEnabled
        self.family = family
        self.quran = quran
        self.prayerIntelligence = prayerIntelligence
    }

    static let `default` = PersistedSettings(
        prayer: PrayerPreferences(),
        notifications: NotificationPreferences(),
        home: nil,
        travel: nil,
        language: .system,
        colorScheme: .system,
        trackingEnabled: true,
        hapticsEnabled: true,
        prepareCardEnabled: true,
        liveActivityEnabled: false,
        onboardingCompleted: false,
        athanEnabled: true
    )
}
