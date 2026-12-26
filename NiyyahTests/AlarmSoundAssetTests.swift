import AVFoundation
import XCTest
@testable import Niyyah

/// Tests that the bundled alarm audio is the *whole* adhan, in a format the system will read.
///
/// Sibling to `NotificationSoundAssetTests`, and the same argument for asserting on the real bundle:
/// the constraint is a property of the file rather than of the code, and nobody finds out they have
/// broken it. What is guarded here is the opposite constraint to the one next door, which is the
/// reason the two cannot share a test. A notification clip must be **under** thirty seconds or iOS
/// silently plays its default chime. An alarm sound must be the **complete** recitation, because an
/// alarm holds until a person stops it and sounds its audio while it holds — hand it a fragment and
/// the fragment repeats at whoever is being called to pray.
///
/// That is the failure `AGENTS.md` (Athan playback) rules out in so many words, and it is a quiet
/// one: everything compiles, a file is found, the alarm fires, and what a person hears is the
/// opening of the adhan over and over. The tests below are what stands between a well-meant swap of
/// the audio and that.
///
/// They skip rather than fail when nothing is bundled. Shipping without the athan audio is a
/// licensing outcome the audit contemplated, not a mistake.
final class AlarmSoundAssetTests: XCTestCase {

    /// The shortest the full adhan could plausibly be. The delivered takes are 2:48 and 3:14; this
    /// is set well below both so that a re-recording or a different reciter does not fail the test,
    /// while anything clip-length still does. The 18.2-second notification clip is the thing being
    /// excluded, and it is excluded by a wide margin.
    private let shortestPlausibleAdhan: TimeInterval = 90

    private func bundledAlarm(for prayer: Prayer) throws -> AVAudioFile? {
        guard let filename = AthanAudio.alarmSoundFilename(for: prayer) else { return nil }
        let name = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            XCTFail("\(filename) was named by AthanAudio but is not in the bundle")
            return nil
        }
        return try AVAudioFile(forReading: url)
    }

    private func duration(of file: AVAudioFile) -> TimeInterval {
        Double(file.length) / file.processingFormat.sampleRate
    }

    // MARK: - In full

    /// The requirement, stated as a test. If this fails, the alarm is looping a fragment.
    func testEveryPrayersAlarmSoundIsTheWholeAdhanAndNotAClip() throws {
        for prayer in Prayer.salah {
            guard let file = try bundledAlarm(for: prayer) else {
                throw XCTSkip("no alarm sound bundled for \(prayer.rawValue)")
            }
            let seconds = duration(of: file)
            XCTAssertGreaterThan(
                seconds, shortestPlausibleAdhan,
                "\(prayer.rawValue)'s alarm sound is \(seconds)s, which is clip length rather than "
                + "the full adhan. An alarm sounds its audio while it holds, so this would repeat "
                + "the opening of the call to prayer until someone stopped it — see AGENTS.md, "
                + "Athan playback."
            )
        }
    }

    /// The notification clip is the specific wrong file most likely to end up here, because it is
    /// the one that was here before and the one a fallback would reach for. Named explicitly so the
    /// failure says which mistake was made.
    func testTheAlarmSoundIsNotTheNotificationClip() throws {
        for prayer in Prayer.salah {
            guard
                let alarm = AthanAudio.alarmSoundFilename(for: prayer),
                let clip = AthanAudio.notificationSoundFilename(for: prayer)
            else { throw XCTSkip("both assets needed to compare them for \(prayer.rawValue)") }
            XCTAssertNotEqual(
                alarm, clip,
                "the alarm for \(prayer.rawValue) resolved to the notification clip. "
                + "AthanAudio.alarmSoundFilename has no clip fallback precisely so this cannot happen."
            )
        }
    }

    // MARK: - In a format the system reads

    func testEveryPrayersAlarmSoundIsAFormatTheSystemAccepts() throws {
        // The system sound facilities read Linear PCM, IMA4, µLaw and aLaw in caf/aiff/wav. mp3 is
        // the trap: the full takes ship as mp3 for `AVAudioPlayer`, and reaching for one of those
        // here would find a file that never sounds.
        let accepted: Set<AudioFormatID> = [
            kAudioFormatLinearPCM,
            kAudioFormatAppleIMA4,
            kAudioFormatULaw,
            kAudioFormatALaw
        ]
        for prayer in Prayer.salah {
            guard let filename = AthanAudio.alarmSoundFilename(for: prayer) else {
                throw XCTSkip("no alarm sound bundled for \(prayer.rawValue)")
            }
            XCTAssertFalse(
                filename.lowercased().hasSuffix(".mp3"),
                "\(filename) is an mp3. The system sound facility does not read mp3 — it would find "
                + "the file and never sound it."
            )
            guard let file = try bundledAlarm(for: prayer) else { continue }
            let format = file.fileFormat.streamDescription.pointee.mFormatID
            XCTAssertTrue(
                accepted.contains(format),
                "\(filename) is format \(format), which the system sound facility does not read"
            )
        }
    }

    /// Mono, because the alarm pair exists to be small enough to bundle beside the mp3s it
    /// duplicates. Not a correctness property — a stereo file would sound fine — but a size one, and
    /// the kind that silently doubles when someone re-exports without thinking about it.
    func testTheAlarmSoundsAreMono() throws {
        for prayer in Prayer.salah {
            guard let file = try bundledAlarm(for: prayer) else {
                throw XCTSkip("no alarm sound bundled for \(prayer.rawValue)")
            }
            XCTAssertEqual(
                file.fileFormat.channelCount, 1,
                "\(prayer.rawValue)'s alarm sound is \(file.fileFormat.channelCount) channels. "
                + "These files are bundled in addition to the mp3s, so the size matters."
            )
        }
    }

    // MARK: - Fajr is actually Fajr

    /// `athan_notification_fajr.wav` is a known byte-identical copy of the regular notification
    /// clip, so the notification at Fajr does not contain *aṣ-ṣalātu khayrun min an-nawm*
    /// (`docs/family-content-credits.md`). The alarm pair is built from two genuinely different
    /// delivered takes, and this is what keeps it that way: the same duplication, made again here,
    /// would be invisible without it.
    func testFajrsAlarmSoundIsADifferentRecordingFromTheOthers() throws {
        guard
            let fajr = AthanAudio.alarmSoundFilename(for: .fajr),
            let dhuhr = AthanAudio.alarmSoundFilename(for: .dhuhr)
        else { throw XCTSkip("both alarm sounds needed to compare them") }

        XCTAssertNotEqual(fajr, dhuhr, "Fajr resolved to the same alarm file as Dhuhr")

        guard
            let fajrFile = try bundledAlarm(for: .fajr),
            let dhuhrFile = try bundledAlarm(for: .dhuhr)
        else { return }

        // Length alone is enough to separate the delivered takes (3:14 against 2:48) and does not
        // require reading two four-megabyte files into memory. A re-recording that happened to match
        // in length would slip through; a copied file could not.
        XCTAssertNotEqual(
            duration(of: fajrFile), duration(of: dhuhrFile), accuracy: 0.01,
            "Fajr's and Dhuhr's alarm sounds are the same length, which is what a copied file looks "
            + "like. Fajr carries aṣ-ṣalātu khayrun min an-nawm and the others do not, so they "
            + "cannot be the same recording."
        )
    }

    func testEveryPrayerResolvesToAnAlarmSoundWhileTheFilesAreBundled() throws {
        guard AthanAudio.alarmSoundFilename(for: .dhuhr) != nil else {
            throw XCTSkip("no alarm audio bundled")
        }
        for prayer in Prayer.salah {
            XCTAssertNotNil(
                AthanAudio.alarmSoundFilename(for: prayer),
                "\(prayer.rawValue) has no alarm sound, so it would silently keep its notification"
            )
        }
    }
}
