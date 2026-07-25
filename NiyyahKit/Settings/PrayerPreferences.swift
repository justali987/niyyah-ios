import Foundation

/// The user's prayer-time settings, in one `Codable` value. This is the single source of truth for
/// *how* times are computed — everything visible in the method/adjustment sheet. Stored as JSON in
/// the App Group so the widget computes the identical times the app shows.
public struct PrayerPreferences: Codable, Equatable, Sendable {
    public var method: CalculationMethod
    /// Only used when `method == .custom`.
    public var customFajrAngle: Double
    public var customIshaAngle: Double
    public var madhhab: Madhhab
    public var highLatitudeRule: HighLatitudeRule
    /// Per-prayer manual correction in whole minutes; the "match my local timetable" escape hatch.
    public var manualOffsets: [Prayer: Int]
    public var elevation: Double

    public init(
        method: CalculationMethod = .dubai,
        customFajrAngle: Double = 18,
        customIshaAngle: Double = 17,
        madhhab: Madhhab = .standard,
        highLatitudeRule: HighLatitudeRule = .middleOfNight,
        manualOffsets: [Prayer: Int] = [:],
        elevation: Double = 0
    ) {
        self.method = method
        self.customFajrAngle = customFajrAngle
        self.customIshaAngle = customIshaAngle
        self.madhhab = madhhab
        self.highLatitudeRule = highLatitudeRule
        self.manualOffsets = manualOffsets
        self.elevation = elevation
    }

    /// Resolves these preferences into the engine's configuration input.
    public var configuration: PrayerCalculationConfiguration {
        let parameters: CalculationParameters
        if method == .custom {
            parameters = CalculationParameters(fajrAngle: customFajrAngle, ishaAngle: customIshaAngle)
        } else {
            parameters = method.parameters()
        }
        return PrayerCalculationConfiguration(
            method: method,
            parameters: parameters,
            madhhab: madhhab,
            highLatitudeRule: highLatitudeRule,
            manualOffsets: manualOffsets,
            elevation: elevation
        )
    }
}

/// How the user is located, captured so the widget (and a cold app launch) can show times before a
/// fresh GPS fix arrives. `isManual` distinguishes a searched city from a live GPS fix.
public struct LocationSnapshot: Codable, Equatable, Sendable {
    public var coordinates: Coordinates
    public var placeName: String
    public var timeZoneIdentifier: String
    public var isManual: Bool

    public init(coordinates: Coordinates, placeName: String, timeZoneIdentifier: String, isManual: Bool) {
        self.coordinates = coordinates
        self.placeName = placeName
        self.timeZoneIdentifier = timeZoneIdentifier
        self.isManual = isManual
    }

    public var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    /// Dubai default for previews / first launch before any location is known.
    public static let placeholder = LocationSnapshot(
        coordinates: .dubai,
        placeName: "Dubai",
        timeZoneIdentifier: "Asia/Dubai",
        isManual: true
    )
}

/// Notification wishes. Kept alongside prayer prefs because the widget/App-Intent side never needs
/// them, but they belong to the same "how the day is set up" bucket and share the App Group store.
public struct NotificationPreferences: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    /// Which of the five prayers may notify. Sunrise is intentionally excluded.
    public var enabledPrayers: Set<Prayer>
    /// Fire an alert exactly at the prayer time.
    public var notifyAtTime: Bool
    /// Minutes-before "prepare" reminder; 0 disables it.
    public var preReminderMinutes: Int

    public init(
        isEnabled: Bool = false,
        enabledPrayers: Set<Prayer> = Set(Prayer.salah),
        notifyAtTime: Bool = true,
        preReminderMinutes: Int = 15
    ) {
        self.isEnabled = isEnabled
        self.enabledPrayers = enabledPrayers
        self.notifyAtTime = notifyAtTime
        self.preReminderMinutes = preReminderMinutes
    }
}

/// Everything the widget and App Intents need to reproduce the app's times, written by the app on
/// every relevant change. The app always writes the *effective* location (home or, in travel mode,
/// the travel city), so consumers never need to know about travel logic.
public struct SharedPrayerContext: Codable, Equatable, Sendable {
    public var location: LocationSnapshot
    public var preferences: PrayerPreferences
    public var notifications: NotificationPreferences
    public var updatedAt: Date
    /// Mirrors `SettingsStore.adhkarWidgetEnabled` — lets the widget show contextual adhkar/hadith
    /// content in place of the plain countdown, or fall back to prayer-only if the user disabled it.

    public var adhkarWidgetEnabled: Bool

    public init(
        location: LocationSnapshot = .placeholder,
        preferences: PrayerPreferences = PrayerPreferences(),
        notifications: NotificationPreferences = NotificationPreferences(),
        updatedAt: Date = .init(timeIntervalSince1970: 0),
        adhkarWidgetEnabled: Bool = true
    ) {
        self.location = location
        self.preferences = preferences
        self.notifications = notifications
        self.updatedAt = updatedAt
        self.adhkarWidgetEnabled = adhkarWidgetEnabled
    }

    /// Custom decoding so a widget-cached context written before this field existed still decodes
    /// (missing key defaults to `true`) instead of failing and falling back to the placeholder context
    /// — see `PersistedSettings`'s identical rationale for `athanEnabled`.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        location = try c.decode(LocationSnapshot.self, forKey: .location)
        preferences = try c.decode(PrayerPreferences.self, forKey: .preferences)
        notifications = try c.decode(NotificationPreferences.self, forKey: .notifications)
        updatedAt = try c.decode(Date.self, forKey: .updatedAt)
        adhkarWidgetEnabled = try c.decodeIfPresent(Bool.self, forKey: .adhkarWidgetEnabled) ?? true
    }
}
