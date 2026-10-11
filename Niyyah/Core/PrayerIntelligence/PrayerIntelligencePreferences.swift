import Foundation

/// Settings for Prayer Intelligence, persisted inside `PersistedSettings` like every other
/// preference. App-side rather than NiyyahKit because the widget has no Prayer Intelligence surface.
///
/// Milestone 1 is deliberately this and nothing else. The flag exists before the feature does, so
/// that every piece added after it arrives already switched off, and so a problem found later is a
/// toggle away from gone rather than a revert away.
///
/// `isEnabled` now defaults to **true**. It shipped as false while the feature was a shell with no
/// entry point behind it; it is no longer one, and a feature nobody can find is not a feature. The
/// flag stays as a rollback and debug switch rather than being deleted, because being able to turn
/// the whole thing off in one place is worth keeping until it has lived on real devices for a while.
///
/// Unlike `FamilyPreferences.isEnabled` or `NotificationPreferences.isEnabled`, defaulting this on
/// prompts nobody and changes nothing without a tap: Prayer Intelligence asks for a location fix only
/// when somebody presses the button for one.
///
/// A stored `false` is still a stored `false` — see `init(from:)`.
struct PrayerIntelligencePreferences: Codable, Equatable, Sendable {

    /// Master switch. Off means no Prayer Intelligence entry point, no screen, no card on Today, and
    /// no behaviour change anywhere in the app. It is gated at the feature's entry points rather than
    /// checked throughout the codebase.
    var isEnabled: Bool

    init(isEnabled: Bool = true) {
        self.isEnabled = isEnabled
    }

    /// Same forward-compatible decoding the rest of the settings blob uses: settings written by a
    /// build that predates this struct must still load, and a field added to it later must not fail
    /// the whole decode and reset everything else a user has chosen.
    ///
    /// The `?? true` applies only when the key is **absent**. Somebody who turned the feature off
    /// has `false` written down, `decodeIfPresent` returns it, and their choice survives this change
    /// — a default is what happens when nothing was chosen, not a licence to overrule someone who
    /// did choose.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
    }
}
