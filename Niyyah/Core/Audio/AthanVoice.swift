import SwiftUI

/// Which recorded call to prayer Rahmah plays.
///
/// One voice ships today, and the picker that presents it has exactly one row. That is not an
/// oversight to be tidied away later — it is the point. The reciter's name belongs beside the
/// control that plays him: a listener should know whose voice is calling them to prayer, and the
/// commission is the entire reason this audio may be distributed at all
/// (`docs/family-content-credits.md`, `docs/ATHAN-AUDIO-AUDIT.md`). A nameless "Play the athan"
/// switch credits nobody and quietly invites the next maintainer to swap the file for one of
/// unknown provenance, which is how the original audit came to be needed.
///
/// Adding a second voice is a case here plus four files in the bundle. Nothing else changes:
/// `AthanAudio` derives every resource name from `resourcePrefix`, the picker enumerates
/// `allCases`, and anything not actually bundled is filtered out before it can be chosen.
enum AthanVoice: String, CaseIterable, Codable, Sendable, Identifiable {

    /// Commissioned for Rahmah and delivered 2 November 2026, with rights assigned in writing.
    /// The bundled takes are the processed ones, recorded with mosque ambience.
    case rahimi

    var id: String { rawValue }

    /// What a fresh install plays, and the fallback when a stored choice is no longer bundled.
    static let `default` = AthanVoice.rahimi

    /// The reciter's own name.
    ///
    /// Deliberately **not** localized. A person's name is not a string to translate, and
    /// transliterating it per locale would make the credit harder to check against the signed
    /// release rather than easier — the name in the app should be the name on the agreement.
    var reciterName: String {
        switch self {
        case .rahimi: "Sayed Walid Rahimi"
        }
    }

    /// How the recording was treated. Localized, because this is a description rather than a name,
    /// and it is what keeps two takes by the same reciter apart once a second one is bundled.
    var treatment: LocalizedStringKey {
        switch self {
        case .rahimi: "Recorded in full, with mosque ambience"
        }
    }

    /// Base name for this voice's files. The six resources follow from it by a fixed scheme, so a
    /// new voice is six correctly-named files and nothing else:
    ///
    /// - `<prefix>` — full recitation, any format `AVAudioPlayer` reads
    /// - `<prefix>_fajr` — the Fajr recitation, which carries *aṣ-ṣalātu khayrun min an-nawm*
    /// - `<prefix>_notification` — the short notification clip, linear PCM only
    /// - `<prefix>_notification_fajr` — the same, for Fajr
    /// - `<prefix>_alarm` — the full recitation again, in a format the system sound facility reads
    /// - `<prefix>_alarm_fajr` — the same, for Fajr
    ///
    /// The alarm pair duplicates the playback pair's *content* because the two are read by different
    /// facilities with different appetites. `AVAudioPlayer` takes the mp3 as delivered; `AlarmKit`
    /// does not read mp3 at all, so the same take ships again as IMA4 in a CAF. Transcoding at
    /// launch instead was considered and rejected — it would spend a person's battery re-deriving a
    /// fixed answer, and it would do it on the path where the adhan is about to be needed.
    ///
    /// `.rahimi` keeps the historical `athan` prefix so the files already in the bundle are found
    /// without being renamed; renaming them would invalidate the audit trail that records exactly
    /// which delivered take each one is.
    var resourcePrefix: String {
        switch self {
        case .rahimi: "athan"
        }
    }

    var playbackName: String { resourcePrefix }
    var fajrPlaybackName: String { "\(resourcePrefix)_fajr" }
    var notificationName: String { "\(resourcePrefix)_notification" }
    var fajrNotificationName: String { "\(resourcePrefix)_notification_fajr" }
    var alarmName: String { "\(resourcePrefix)_alarm" }
    var fajrAlarmName: String { "\(resourcePrefix)_alarm_fajr" }

    /// Which playback resources to try, in order, for a prayer.
    ///
    /// Fajr falls back to the ordinary adhan when no Fajr recording is bundled for this voice — a
    /// build carrying only the general file should still play something at Fajr rather than fall
    /// silent. It does **not** fall back to a different voice: hearing one reciter at Fajr and
    /// another at Maghrib would read as a bug, and the voice is now something the user chose.
    func playbackNames(for prayer: Prayer) -> [String] {
        prayer == .fajr ? [fajrPlaybackName, playbackName] : [playbackName]
    }

    func notificationNames(for prayer: Prayer) -> [String] {
        prayer == .fajr ? [fajrNotificationName, notificationName] : [notificationName]
    }

    /// Which alarm resources to try, in order, for a prayer.
    ///
    /// Same Fajr-then-general order as the other two, and for the same reason: a build carrying only
    /// the general take should still sound at Fajr. Unlike the notification clip, the Fajr alarm
    /// file really is a different recitation — `athan_notification_fajr.wav` is a known copy of the
    /// regular clip, so the notification at Fajr does not contain *aṣ-ṣalātu khayrun min an-nawm*
    /// (`docs/family-content-credits.md`). The alarm path is built from the delivered full takes,
    /// which are genuinely two recordings, so Fajr sounds like Fajr here.
    func alarmNames(for prayer: Prayer) -> [String] {
        prayer == .fajr ? [fajrAlarmName, alarmName] : [alarmName]
    }
}
