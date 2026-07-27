import Foundation

/// Parent-controlled settings for the Family section, persisted inside `PersistedSettings` like every
/// other preference. App-side (not NiyyahKit) because the widget has no Family surface.
///
/// Everything here defaults to *off or conservative*: the section is invisible until a parent turns
/// it on, and once on it comes with a limit already set rather than unlimited-by-default. Same
/// principle as `NotificationPreferences.isEnabled` and `liveActivityEnabled` — Niyyah asks first.
struct FamilyPreferences: Codable, Equatable, Sendable {
    /// Master switch. Off means the Today card and the shelf don't exist at all.
    var isEnabled: Bool

    /// Minutes of clips per day. `0` means no limit — a deliberate, explicit choice a parent has to
    /// make, not the default.
    var dailyLimitMinutes: Int

    /// When on, the shelf stays closed until at least one of today's prayers has been logged.
    /// Nothing else on the market can do this; it's the whole reason this section lives in a prayer
    /// app rather than a standalone one. Off by default — it's an opinionated arrangement, and a
    /// parent should opt into it rather than discover it.
    var requirePrayerLogged: Bool

    /// Reads each caption aloud with the on-device speech synthesiser. See `ClipNarrator` for why
    /// this never speaks the Arabic line.
    var narrationEnabled: Bool

    var ageFilter: ClipAgeFilter

    init(
        isEnabled: Bool = false,
        dailyLimitMinutes: Int = 15,
        requirePrayerLogged: Bool = false,
        narrationEnabled: Bool = true,
        ageFilter: ClipAgeFilter = .all
    ) {
        self.isEnabled = isEnabled
        self.dailyLimitMinutes = dailyLimitMinutes
        self.requirePrayerLogged = requirePrayerLogged
        self.narrationEnabled = narrationEnabled
        self.ageFilter = ageFilter
    }

    /// Same forward-compatible decoding the rest of the settings blob uses: a field added later must
    /// not fail the whole decode and reset a parent's limits.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        dailyLimitMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyLimitMinutes) ?? 15
        requirePrayerLogged = try c.decodeIfPresent(Bool.self, forKey: .requirePrayerLogged) ?? false
        narrationEnabled = try c.decodeIfPresent(Bool.self, forKey: .narrationEnabled) ?? true
        ageFilter = try c.decodeIfPresent(ClipAgeFilter.self, forKey: .ageFilter) ?? .all
    }

    /// The options offered in Family settings. `0` is rendered as "No limit".
    static let limitOptions = [10, 15, 20, 30, 45, 0]
}
