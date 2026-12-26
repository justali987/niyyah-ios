import Foundation

/// Which athan audio is actually in the bundle, in one place.
///
/// Two separate assets exist per voice, for two separate reasons, with two separate format
/// constraints: the full recitation `AthanPlayer` plays while the app is foregrounded, and a short
/// clip iOS attaches to the at-time notification — local notifications only accept Linear PCM in
/// WAV/AIFF/CAF and silently fall back to the default chime at 30 seconds or more, so it cannot be
/// the same file.
///
/// Before this type existed each lookup lived privately beside its own consumer, and nothing asked
/// the combined question — so More showed "Play the athan" unconditionally. With neither asset
/// bundled that toggle governs nothing: `AthanPlayer.syncPlayback` returns early and the
/// notification falls back to the default sound.
///
/// Resource names now come from `AthanVoice` rather than being spelled out here, so a second
/// reciter is four files plus a case. The `…ResourceName` statics below are kept as the default
/// voice's names: they are what the rest of the app and its tests have always referred to, and
/// re-pointing them is cheaper and clearer than renaming every call site to say "default" aloud.
enum AthanAudio {

    // MARK: - The default voice's resource names

    static var playbackResourceName: String { AthanVoice.default.playbackName }
    static var notificationResourceName: String { AthanVoice.default.notificationName }

    /// Fajr has its own recitation. The Fajr adhan includes *aṣ-ṣalātu khayrun min an-nawm*
    /// ("prayer is better than sleep"), which the other four do not, so playing the ordinary adhan
    /// at Fajr would be quietly wrong rather than merely generic.
    static var fajrPlaybackResourceName: String { AthanVoice.default.fajrPlaybackName }
    static var fajrNotificationResourceName: String { AthanVoice.default.fajrNotificationName }

    /// Which resource names to try, in order, for a prayer.
    ///
    /// Fajr falls back to the ordinary adhan when no Fajr recording is bundled. That fallback is
    /// deliberate: a build carrying only the general file should still play something at Fajr rather
    /// than fall silent, and `AthanPlayer` already treats "nothing bundled" as a no-op.
    static func playbackNames(for prayer: Prayer, voice: AthanVoice = .default) -> [String] {
        voice.playbackNames(for: prayer)
    }

    static func notificationNames(for prayer: Prayer, voice: AthanVoice = .default) -> [String] {
        voice.notificationNames(for: prayer)
    }

    static func alarmNames(for prayer: Prayer, voice: AthanVoice = .default) -> [String] {
        voice.alarmNames(for: prayer)
    }

    static func chainNames(for prayer: Prayer, voice: AthanVoice = .default) -> [String] {
        voice.chainNames(for: prayer)
    }

    /// Every format `AVAudioPlayer` plays natively on iOS 17, so a licensed recording can be dropped
    /// in as whatever it arrives as, without conversion.
    static let playbackExtensions = ["mp3", "m4a", "wav", "aac", "flac", "caf"]

    /// Only what `UNNotificationSound` accepts. Deliberately excludes mp3 — a bundled mp3 does not
    /// error, it just silently plays the default chime instead, which is how the notification athan
    /// came to be missing in the first place.
    static let notificationExtensions = ["wav", "caf", "aiff"]

    /// What `AlarmKit`'s `AlertSound.named(_:)` accepts. The same container list as the notification
    /// one, with `caf` first because that is what the full-length takes actually ship as: IMA4 is
    /// four-to-one against linear PCM, which is the difference between 3.9 MB and 14.8 MB for the
    /// regular adhan, and the only way the whole recitation is worth bundling twice.
    static let alarmExtensions = ["caf", "wav", "aiff"]

    /// What is present.
    struct Availability: Equatable {
        let hasPlayback: Bool
        let hasNotificationSound: Bool

        /// Whether offering the athan at all is meaningful. When this is `false`, every athan control
        /// in the app is a control over nothing.
        var hasAny: Bool { hasPlayback || hasNotificationSound }
    }

    // MARK: - Availability

    /// Resolves availability through a caller-supplied existence check.
    ///
    /// Kept separate from `current` so the decision is testable without a bundle. A test asserting on
    /// `Bundle.main` would pin whichever files happen to be shipping — and these files are expected
    /// to be replaced or removed — so it would fail for a reason that has nothing to do with the
    /// logic it was meant to guard.
    ///
    /// Asks the question across **every** voice, not only the default one, and considers the
    /// Fajr-specific names as well as the general ones: a build carrying only a Fajr recording, or
    /// only a non-default reciter, still has an athan to offer, so the controls should still appear.
    ///
    /// The alarm pair is deliberately **not** part of this. The alarm is an addition to the
    /// notification path rather than an alternative to it — the toggle that turns it on lives inside
    /// the athan section and is reached only once `hasAny` is true — so a third flag here would have
    /// no consumer and would invite someone to wire the athan controls to a file the notification
    /// facility cannot read.
    static func availability(
        voices: [AthanVoice] = AthanVoice.allCases,
        resourceExists: (String, String) -> Bool
    ) -> Availability {
        func anyExists(_ names: [String], _ extensions: [String]) -> Bool {
            names.contains { name in extensions.contains { resourceExists(name, $0) } }
        }
        return Availability(
            hasPlayback: voices.contains {
                anyExists([$0.playbackName, $0.fajrPlaybackName], playbackExtensions)
            },
            hasNotificationSound: voices.contains {
                anyExists([$0.notificationName, $0.fajrNotificationName], notificationExtensions)
            }
        )
    }

    /// Availability in the running app's own bundle.
    static var current: Availability {
        availability { name, ext in Bundle.main.url(forResource: name, withExtension: ext) != nil }
    }

    /// The voices this build can actually play, in declaration order.
    ///
    /// The picker is built from this rather than from `AthanVoice.allCases`, so a voice whose files
    /// were pulled from the bundle — the licensing outcome the audit contemplated, or simply a build
    /// that did not carry them — cannot be offered and then fall silent when chosen.
    static func availableVoices(resourceExists: (String, String) -> Bool) -> [AthanVoice] {
        AthanVoice.allCases.filter { voice in
            availability(voices: [voice], resourceExists: resourceExists).hasAny
        }
    }

    static var availableVoicesInBundle: [AthanVoice] {
        availableVoices { name, ext in Bundle.main.url(forResource: name, withExtension: ext) != nil }
    }

    /// The voice to actually use, given what the user chose.
    ///
    /// A stored choice is honoured only while it is still playable; otherwise this falls back to the
    /// first voice that is. The alternative — keeping a name on screen for audio the app can no
    /// longer play — is the worst of both, a settings row crediting a reciter nobody will hear.
    static func resolvedVoice(preferred: AthanVoice, available: [AthanVoice]? = nil) -> AthanVoice? {
        let voices = available ?? availableVoicesInBundle
        return voices.contains(preferred) ? preferred : voices.first
    }

    // MARK: - Lookups

    /// The recitation `AthanPlayer` plays for a prayer, or `nil` when nothing suitable is bundled.
    static func playbackURL(for prayer: Prayer, voice: AthanVoice = .default) -> URL? {
        voice.playbackNames(for: prayer)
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
    static func notificationSoundFilename(for prayer: Prayer, voice: AthanVoice = .default) -> String? {
        filename(from: voice.notificationNames(for: prayer), extensions: notificationExtensions)
    }

    /// The filename `AlarmKit` needs for a prayer, or `nil` when the full-length take is not bundled.
    ///
    /// **There is deliberately no fallback to the notification clip.** It would compile, it would
    /// find a file, and it would be the wrong answer. An alarm holds until a person stops it and
    /// sounds its audio while it holds, so handing it the 18.2-second clip means the opening of the
    /// adhan repeating at whoever is being called to pray. `AGENTS.md` (Athan playback) rules that
    /// out in so many words, and it is right to: a fragment of the call to prayer on a loop is a
    /// worse outcome than the short clip it was meant to improve on, because what repeats is
    /// scripture broken mid-phrase.
    ///
    /// Returning `nil` instead costs nothing. `AdhanAlarmScheduler.replaceAll` skips a prayer it has
    /// no sound for, reports it as not accepted, and `NotificationScheduler` leaves that prayer's
    /// ordinary notification in place with its own chime. The failure mode is today's behaviour, not
    /// silence and not a loop.
    static func alarmSoundFilename(for prayer: Prayer, voice: AthanVoice = .default) -> String? {
        filename(from: voice.alarmNames(for: prayer), extensions: alarmExtensions)
    }

    /// Every chain segment for a prayer, or an empty array if even one of them is missing.
    ///
    /// **All or nothing, deliberately.** A partial chain is the worst available outcome: it is the
    /// adhan starting and then stopping partway through, which sounds like a bug and breaks the
    /// recitation mid-phrase. `AGENTS.md` (Athan playback) forbids the related failure of looping a
    /// fragment, and for the same reason — what gets mangled is scripture. So a build that shipped
    /// six of the seven Fajr files gets no chain at all, and falls back to the single trimmed clip
    /// that has always worked.
    ///
    /// Resolved through the bundle rather than assumed, because the segments are generated assets
    /// and a release that forgot to regenerate them after a new recitation was delivered would
    /// otherwise play the old voice's Fajr in the new voice's build.
    static func chainSoundFilenames(for prayer: Prayer, voice: AthanVoice = .default) -> [String] {
        let names = voice.chainNames(for: prayer)
        guard !names.isEmpty else { return [] }
        let resolved = names.compactMap { filename(from: [$0], extensions: notificationExtensions) }
        return resolved.count == names.count ? resolved : []
    }

    /// First `name.ext` that exists in the bundle, trying each name against every extension.
    private static func filename(from names: [String], extensions: [String]) -> String? {
        names
            .lazy
            .compactMap { name in
                extensions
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
