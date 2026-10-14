import Foundation

/// Which athan audio is actually in the bundle, in one place.
///
/// Two separate assets exist, for two separate reasons, with two separate format constraints:
/// `athan.*` is the full recitation `AthanPlayer` plays while the app is foregrounded, and
/// `athan_notification.*` is the short clip iOS attaches to the at-time notification — local
/// notifications only accept Linear PCM in WAV/AIFF/CAF and silently fall back to the default chime
/// at 30 seconds or more, so it cannot be the same file.
///
/// Before this type existed each lookup lived privately beside its own consumer, and nothing asked
/// the combined question — so More showed "Play the athan" unconditionally. With neither asset
/// bundled that toggle governs nothing: `AthanPlayer.checkAndPlay` returns early and the notification
/// falls back to the default sound. That is not a theoretical state. The two files shipping today are
/// undocumented placeholders pending a licensing decision (`docs/ATHAN-AUDIO-AUDIT.md`), and removing
/// them is one of the resolutions on the table.
enum AthanAudio {

    static let playbackResourceName = "athan"
    static let notificationResourceName = "athan_notification"

    /// Every format `AVAudioPlayer` plays natively on iOS 17, so a licensed recording can be dropped
    /// in as whatever it arrives as, without conversion.
    static let playbackExtensions = ["mp3", "m4a", "wav", "aac", "flac", "caf"]

    /// Only what `UNNotificationSound` accepts. Deliberately excludes mp3 — a bundled mp3 does not
    /// error, it just silently plays the default chime instead, which is how the notification athan
    /// came to be missing in the first place.
    static let notificationExtensions = ["wav", "caf", "aiff"]

    /// What is present.
    struct Availability: Equatable {
        let hasPlayback: Bool
        let hasNotificationSound: Bool

        /// Whether offering the athan at all is meaningful. When this is `false`, every athan control
        /// in the app is a control over nothing.
        var hasAny: Bool { hasPlayback || hasNotificationSound }
    }

    /// Resolves availability through a caller-supplied existence check.
    ///
    /// Kept separate from `current` so the decision is testable without a bundle. A test asserting on
    /// `Bundle.main` would pin whichever files happen to be shipping — and these files are expected
    /// to be replaced or removed — so it would fail for a reason that has nothing to do with the
    /// logic it was meant to guard.
    static func availability(resourceExists: (String, String) -> Bool) -> Availability {
        Availability(
            hasPlayback: playbackExtensions.contains { resourceExists(playbackResourceName, $0) },
            hasNotificationSound: notificationExtensions.contains { resourceExists(notificationResourceName, $0) }
        )
    }

    /// Availability in the running app's own bundle.
    static var current: Availability {
        availability { name, ext in Bundle.main.url(forResource: name, withExtension: ext) != nil }
    }

    /// The file `AthanPlayer` plays, or `nil` when no playback asset is bundled.
    static var playbackURL: URL? {
        let name = playbackResourceName
        return playbackExtensions
            .lazy
            .compactMap { Bundle.main.url(forResource: name, withExtension: $0) }
            .first
    }

    /// The filename `UNNotificationSound` needs, or `nil` when no notification asset is bundled.
    static var notificationSoundFilename: String? {
        let name = notificationResourceName
        return notificationExtensions
            .lazy
            .compactMap { ext -> String? in
                Bundle.main.url(forResource: name, withExtension: ext) == nil ? nil : "\(name).\(ext)"
            }
            .first
    }
}
