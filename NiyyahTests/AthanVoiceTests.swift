import XCTest
@testable import Niyyah

/// Tests for the adhan voice picker.
///
/// The picker exists because "Play the athan" named nobody, and the one reason Rahmah may ship this
/// audio at all is that it was commissioned from a named reciter with rights assigned in writing
/// (`docs/ATHAN-AUDIO-AUDIT.md`). Two classes of mistake would undo that, and both are cheap to
/// guard here: renaming the default voice's resources so the bundled files stop being found, and
/// offering a voice the build cannot actually play.
///
/// Like `AthanAudioAvailabilityTests`, everything goes through an injected existence check rather
/// than `Bundle.main` — the audio is expected to change, and a test pinned to today's bundle would
/// fail for reasons unrelated to the logic it guards.
final class AthanVoiceTests: XCTestCase {

    private func voices(containing present: Set<String>) -> [AthanVoice] {
        AthanAudio.availableVoices { name, ext in present.contains("\(name).\(ext)") }
    }

    // MARK: - The files already in the bundle must keep being found

    /// The one test here that would catch a genuinely expensive mistake.
    ///
    /// `AthanAudio`'s resource names are now derived from `AthanVoice.resourcePrefix` instead of
    /// being spelled out. If that prefix were ever "tidied" to something more descriptive, every
    /// lookup would miss, every athan control would vanish from More, and the app would simply go
    /// quiet at prayer time — with nothing failing loudly enough to notice. These four names are
    /// also the ones `docs/family-content-credits.md` records against each delivered take, so they
    /// are part of the provenance trail, not just a convention.
    func testTheDefaultVoiceStillUsesTheHistoricalResourceNames() {
        XCTAssertEqual(AthanVoice.default.playbackName, "athan")
        XCTAssertEqual(AthanVoice.default.fajrPlaybackName, "athan_fajr")
        XCTAssertEqual(AthanVoice.default.notificationName, "athan_notification")
        XCTAssertEqual(AthanVoice.default.fajrNotificationName, "athan_notification_fajr")
    }

    /// The `…ResourceName` statics are what the rest of the app and its older tests refer to. They
    /// now forward to the default voice, and the two must not be able to drift apart.
    func testTheLegacyStaticsAndTheDefaultVoiceAgree() {
        XCTAssertEqual(AthanAudio.playbackResourceName, AthanVoice.default.playbackName)
        XCTAssertEqual(AthanAudio.fajrPlaybackResourceName, AthanVoice.default.fajrPlaybackName)
        XCTAssertEqual(AthanAudio.notificationResourceName, AthanVoice.default.notificationName)
        XCTAssertEqual(
            AthanAudio.fajrNotificationResourceName, AthanVoice.default.fajrNotificationName
        )
    }

    /// Every voice must own a distinct prefix, or two reciters would share files and the picker
    /// would silently play the same recording under two names.
    func testEveryVoiceHasItsOwnResourcePrefix() {
        let prefixes = AthanVoice.allCases.map(\.resourcePrefix)
        XCTAssertEqual(Set(prefixes).count, prefixes.count, "two voices share a resource prefix")
    }

    /// A reciter's name is a name. If one ever arrives empty the row would render blank, which is
    /// worse than no picker at all — the screen's entire job is to say whose voice this is.
    func testEveryVoiceIsNamed() {
        for voice in AthanVoice.allCases {
            XCTAssertFalse(
                voice.reciterName.trimmingCharacters(in: .whitespaces).isEmpty,
                "\(voice.rawValue) has no reciter name"
            )
        }
    }

    // MARK: - Only offer what can actually play

    func testAVoiceWithNoFilesIsNotOffered() {
        XCTAssertEqual(voices(containing: []), [])
        XCTAssertEqual(voices(containing: ["chime.wav", "something_else.mp3"]), [])
    }

    func testAVoiceWithOnlyAFajrRecordingIsStillOffered() {
        XCTAssertEqual(voices(containing: ["athan_fajr.mp3"]), [.rahimi])
    }

    /// A notification clip alone is enough: the user still hears that voice at prayer time, even
    /// though the full recitation is missing, so the choice is meaningful.
    func testAVoiceWithOnlyANotificationClipIsStillOffered() {
        XCTAssertEqual(voices(containing: ["athan_notification.wav"]), [.rahimi])
    }

    /// An mp3 is not a valid notification sound — iOS accepts only linear PCM and otherwise plays
    /// the default chime — so an mp3 under the *notification* name proves nothing is playable.
    func testAnMP3UnderTheNotificationNameDoesNotMakeAVoiceAvailable() {
        XCTAssertEqual(voices(containing: ["athan_notification.mp3"]), [])
    }

    // MARK: - Resolving what the user chose

    func testAStoredChoiceIsHonouredWhenItIsPlayable() {
        XCTAssertEqual(
            AthanAudio.resolvedVoice(preferred: .rahimi, available: [.rahimi]), .rahimi
        )
    }

    /// The case the fallback exists for: audio pulled from a build must not leave a settings row
    /// naming a reciter the app can no longer play.
    func testAnUnplayableChoiceFallsBackRatherThanNamingSilence() {
        XCTAssertNil(AthanAudio.resolvedVoice(preferred: .rahimi, available: []))
    }

    // MARK: - Fajr

    /// Fajr first, the ordinary adhan second. The Fajr call includes a line the other four do not,
    /// so playing the general recording at Fajr is wrong rather than merely generic — but falling
    /// back to it beats falling silent.
    func testFajrPrefersItsOwnRecordingAndFallsBackToTheOrdinaryOne() {
        XCTAssertEqual(
            AthanVoice.default.playbackNames(for: .fajr),
            [AthanVoice.default.fajrPlaybackName, AthanVoice.default.playbackName]
        )
        XCTAssertEqual(
            AthanVoice.default.notificationNames(for: .fajr),
            [AthanVoice.default.fajrNotificationName, AthanVoice.default.notificationName]
        )
        XCTAssertEqual(
            AthanVoice.default.alarmNames(for: .fajr),
            [AthanVoice.default.fajrAlarmName, AthanVoice.default.alarmName]
        )
    }

    /// The fallback must stay inside one voice. Hearing one reciter at Fajr and another at Maghrib
    /// would read as a bug, and the voice is now something the user picked on purpose.
    func testNoPrayerEverFallsBackToADifferentVoice() {
        for voice in AthanVoice.allCases {
            for prayer in Prayer.salah {
                let names = voice.playbackNames(for: prayer)
                    + voice.notificationNames(for: prayer)
                    + voice.alarmNames(for: prayer)
                for name in names {
                    XCTAssertTrue(
                        name.hasPrefix(voice.resourcePrefix),
                        "\(voice.rawValue) would reach for \(name) at \(prayer.rawValue)"
                    )
                }
            }
        }
    }

    /// Every prayer but Fajr asks for exactly one recording — no speculative fallbacks to chase
    /// when something does not play.
    func testTheOtherPrayersAskForExactlyOneRecording() {
        for prayer in Prayer.salah where prayer != .fajr {
            XCTAssertEqual(AthanVoice.default.playbackNames(for: prayer).count, 1)
            XCTAssertEqual(AthanVoice.default.notificationNames(for: prayer).count, 1)
            XCTAssertEqual(AthanVoice.default.alarmNames(for: prayer).count, 1)
        }
    }

    // MARK: - The alarm pair

    /// The six resources are three pairs, and each pair has to be distinct from the other two. A
    /// name collision would mean one facility quietly reading another's file: the alarm finding the
    /// 18-second clip, or `AVAudioPlayer` finding a CAF where it expected the delivered mp3.
    func testEveryResourceNameIsDistinct() {
        for voice in AthanVoice.allCases {
            let names = [
                voice.playbackName, voice.fajrPlaybackName,
                voice.notificationName, voice.fajrNotificationName,
                voice.alarmName, voice.fajrAlarmName
            ]
            XCTAssertEqual(
                Set(names).count, names.count,
                "\(voice.rawValue) has two resources sharing a name: \(names)"
            )
        }
    }

    /// `_alarm` must not be a prefix of `_alarm_fajr` in the wrong direction, and neither may
    /// collide with the notification names by a substring accident. Asserted on the literal shape
    /// because this is what `Bundle.main.url(forResource:)` is handed.
    func testTheDefaultVoicesAlarmNamesAreTheExpectedFiles() {
        XCTAssertEqual(AthanVoice.default.alarmName, "athan_alarm")
        XCTAssertEqual(AthanVoice.default.fajrAlarmName, "athan_alarm_fajr")
    }

    /// Adding a voice is meant to be a case plus six files. If a new case ever derives its alarm
    /// names from something other than the prefix, this catches it before the files go missing.
    func testEveryVoicesAlarmNamesFollowFromItsPrefix() {
        for voice in AthanVoice.allCases {
            XCTAssertEqual(voice.alarmName, "\(voice.resourcePrefix)_alarm")
            XCTAssertEqual(voice.fajrAlarmName, "\(voice.resourcePrefix)_alarm_fajr")
        }
    }
}
