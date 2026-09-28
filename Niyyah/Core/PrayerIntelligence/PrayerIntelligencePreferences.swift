import Foundation

/// Settings for Prayer Intelligence, persisted inside `PersistedSettings` like every other
/// preference. App-side rather than NiyyahKit because the widget has no Prayer Intelligence surface.
///
/// Milestone 1 is deliberately this and nothing else. The flag exists before the feature does, so
/// that every piece added after it arrives already switched off, and so a problem found later is a
/// toggle away from gone rather than a revert away.
///
/// `isEnabled` defaults to **false**, which is the same rule `FamilyPreferences.isEnabled`,
/// `NotificationPreferences.isEnabled` and `liveActivityEnabled` already follow: Rahmah asks first.
/// Here it carries a second meaning — while the feature is being built, off means the app behaves
/// exactly as the shipping version does, for everyone including the person testing it.
struct PrayerIntelligencePreferences: Codable, Equatable, Sendable {

    /// Master switch. Off means no Prayer Intelligence entry point, no screen, and no behaviour
    /// change anywhere in the app. It is gated once, at the feature's entry point, rather than
    /// checked throughout the codebase.
    var isEnabled: Bool

    init(isEnabled: Bool = false) {
        self.isEnabled = isEnabled
    }

    /// Same forward-compatible decoding the rest of the settings blob uses: settings written by a
    /// build that predates this struct must still load, and a field added to it later must not fail
    /// the whole decode and reset everything else a user has chosen.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
    }
}
