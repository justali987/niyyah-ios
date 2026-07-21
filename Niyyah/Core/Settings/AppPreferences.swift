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
        onboardingCompleted: false
    )
}
