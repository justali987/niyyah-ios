import AVFoundation
import XCTest
@testable import Niyyah

/// Tests that the bundled notification clips are something iOS will actually play.
///
/// These assert on the **real bundle**, which `AthanAudioAvailabilityTests` deliberately avoids —
/// its reasoning being that the files are expected to be replaced, so pinning today's assets would
/// break tests for a reason unrelated to the logic. That reasoning is right about availability and
/// wrong here, because the constraint these guard is a property of the file rather than of the code,
/// and it is one nobody finds out they have broken.
///
/// `UNNotificationSound` has no error path. Hand it a clip of thirty seconds or longer, or one that
/// is not linear PCM in WAV/AIFF/CAF, and iOS does not refuse it or log anything — it silently
/// substitutes the default chime. The athan simply stops being the athan, on a device, at Fajr,
/// which is the one prayer where the notification is the only version most people hear. A test is
/// the only thing standing between a well-meant swap of the audio file and that.
///
/// So the replacement these tests would "break" is exactly the event worth catching. They skip
/// rather than fail when no clip is bundled, which is the case the neighbouring file was protecting:
/// shipping without the audio is a licensing outcome, not a mistake.
final class NotificationSoundAssetTests: XCTestCase {

    /// Apple's cap. Thirty seconds *or longer* falls back, so the limit is exclusive.
    private let hardLimit: TimeInterval = 30

    private func bundledClip(for prayer: Prayer) throws -> AVAudioFile? {
        guard let filename = AthanAudio.notificationSoundFilename(for: prayer) else { return nil }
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

    // MARK: - The silent-fallback cliff

    func testEveryPrayersNotificationClipIsShorterThanApplesLimit() throws {
        for prayer in Prayer.salah {
            guard let file = try bundledClip(for: prayer) else {
                throw XCTSkip("no notification clip bundled for \(prayer.rawValue)")
            }
            let seconds = duration(of: file)
            XCTAssertLessThan(
                seconds, hardLimit,
                "\(prayer.rawValue)'s notification clip is \(seconds)s. At 30s or longer iOS plays "
                + "its default chime instead, with no error anywhere."
            )
            XCTAssertGreaterThan(seconds, 1, "\(prayer.rawValue)'s clip is \(seconds)s — effectively empty")
        }
    }

    func testEveryPrayersNotificationClipIsAFormatNotificationsAccept() throws {
        // Linear PCM only. An mp3 renamed to .wav is the trap, and it fails the same silent way.
        for prayer in Prayer.salah {
            guard let file = try bundledClip(for: prayer) else {
                throw XCTSkip("no notification clip bundled for \(prayer.rawValue)")
            }
            let description = file.fileFormat.streamDescription.pointee
            XCTAssertEqual(
                description.mFormatID, kAudioFormatLinearPCM,
                "\(prayer.rawValue)'s clip is format id \(description.mFormatID), not linear PCM. "
                + "iOS will play its default chime instead and say nothing."
            )
            XCTAssertGreaterThan(
                description.mSampleRate, 0,
                "\(prayer.rawValue)'s clip reports no sample rate"
            )
            XCTAssertTrue(
                AthanAudio.notificationExtensions.contains(
                    (AthanAudio.notificationSoundFilename(for: prayer)! as NSString).pathExtension
                ),
                "\(prayer.rawValue)'s clip has an extension iOS notifications do not accept"
            )
        }
    }

    // MARK: - The cut point

    func testTheClipEndsQuietlyRatherThanMidPhrase() throws {
        // Why this matters more than the length: iOS retracts the notification banner after a few
        // seconds on an unlocked phone and stops the sound wherever it has reached, which no app can
        // prevent. A clip can therefore only guarantee that what is heard is whole if it *ends*
        // whole. The 25-second version this replaced was cut 1.6 seconds into a 12-second phrase.
        //
        // Asserted as the audio actually fading out, not as a duration, so re-cutting the recitation
        // at a different phrase boundary is free and only an abrupt ending fails.
        guard let file = try bundledClip(for: .maghrib) else {
            throw XCTSkip("no notification clip bundled")
        }
        let format = file.processingFormat
        let tail = AVAudioFrameCount(min(Double(file.length), 0.25 * format.sampleRate))
        guard tail > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: tail) else {
            return XCTFail("could not read the end of the clip")
        }
        file.framePosition = file.length - AVAudioFramePosition(tail)
        try file.read(into: buffer, frameCount: tail)

        guard let samples = buffer.floatChannelData?[0] else {
            return XCTFail("clip is not float-convertible PCM")
        }
        var peak: Float = 0
        for index in 0..<Int(buffer.frameLength) {
            peak = max(peak, abs(samples[index]))
        }
        // -45 dBFS. Reverb decay passes; a phrase chopped mid-word does not.
        XCTAssertLessThan(
            peak, 0.0056,
            "the clip's last 0.25s peaks at \(peak) — it ends mid-sound, which is heard as broken "
            + "rather than brief"
        )
    }
}
