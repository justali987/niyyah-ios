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

    /// Fajr has its own recitation. The Fajr adhan includes *aṣ-ṣalātu khayrun min an-nawm*
    /// ("prayer is better than sleep"), which the other four do not, so playing the ordinary adhan
    /// at Fajr would be quietly wrong rather than merely generic.
    static let fajrPlaybackResourceName = "athan_fajr"
    static let fajrNotificationResourceName = "athan_notification_fajr"

    /// Which resource names to try, in order, for a prayer.
    ///
    /// Fajr falls back to the ordinary adhan when no Fajr recording is bundled. That fallback is
    /// deliberate: a build carrying only the general file should still play something at Fajr rather
    /// than fall silent, and §`AthanPlayer` already treats "nothing bundled" as a no-op.
    static func playbackNames(for prayer: Prayer) -> [String] {
        prayer == .fajr ? [fajrPlaybackResourceName, playbackResourceName] : [playbackResourceName]
    }

    static func notificationNames(for prayer: Prayer) -> [String] {
        prayer == .fajr ? [fajrNotificationResourceName, notificationResourceName] : [notificationResourceName]
    }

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
    /// Considers the Fajr-specific names as well as the general ones: a build carrying only a Fajr
    /// recording still has an athan to offer, so the controls should still appear.
    static func availability(resourceExists: (String, String) -> Bool) -> Availability {
        func anyExists(_ names: [String], _ extensions: [String]) -> Bool {
            names.contains { name in extensions.contains { resourceExists(name, $0) } }
        }
        return Availability(
            hasPlayback: anyExists([playbackResourceName, fajrPlaybackResourceName], playbackExtensions),
            hasNotificationSound: anyExists(
                [notificationResourceName, fajrNotificationResourceName], notificationExtensions
            )
        )
    }

    /// Availability in the running app's own bundle.
    static var current: Availability {
        availability { name, ext in Bundle.main.url(forResource: name, withExtension: ext) != nil }
    }

    /// The recitation `AthanPlayer` plays for a prayer, or `nil` when nothing suitable is bundled.
    static func playbackURL(for prayer: Prayer) -> URL? {
        playbackNames(for: prayer)
            .lazy
            .compactMap { name in
                playbackExtensions
                    .lazy
                    .compactMap { Bundle.main.url(forResource: name, withExtension: $0) }
                    .first
            }
            .first
    }

    /// The filename `UNNotificationSound` needs for a prayer, or `nil` when nothing is bundled.
    static func notificationSoundFilename(for prayer: Prayer) -> String? {
        notificationNames(for: prayer)
            .lazy
            .compactMap { name in
                notificationExtensions
                    .lazy
                    .compactMap { ext -> String? in
                        Bundle.main.url(forResource: name, withExtension: ext) == nil
                            ? nil
                            : "\(name).\(ext)"
                    }
                    .first
            }
            .first
    }
}
