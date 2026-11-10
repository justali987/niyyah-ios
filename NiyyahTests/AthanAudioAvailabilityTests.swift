import XCTest
@testable import Niyyah

/// Tests for whether the app believes it has an athan to play.
///
/// The bug these exist for: `AthanPlayer.hasBundledAudio` was written on day one, correctly, and then
/// never called from anywhere. More showed "Play the athan" unconditionally, so a build shipped
/// without the audio — the likely outcome of the licensing review in `docs/ATHAN-AUDIO-AUDIT.md` —
/// would have offered a switch that silently governed nothing.
///
/// Everything here goes through `AthanAudio.availability(resourceExists:)` rather than `Bundle.main`,
/// deliberately. The test host shares the app's bundle, so asserting on the real bundle would pin
/// whichever files happen to be shipping today — and these files are expected to be replaced or
/// removed, which would break these tests for a reason unrelated to the logic they guard.
final class AthanAudioAvailabilityTests: XCTestCase {

    /// A stub bundle: the set of `name.ext` pairs that "exist".
    private func availability(containing present: Set<String>) -> AthanAudio.Availability {
        AthanAudio.availability { name, ext in present.contains("\(name).\(ext)") }
    }

    // MARK: - Neither asset

    func testAnEmptyBundleOffersNoAthanAtAll() {
        let result = availability(containing: [])
        XCTAssertFalse(result.hasPlayback)
        XCTAssertFalse(result.hasNotificationSound)
        XCTAssertFalse(result.hasAny, "with no athan asset, More must not offer an athan switch")
    }

    func testUnrelatedAudioInTheBundleIsNotMistakenForAnAthan() {
        // The family clips and any future sound effects live in the same bundle.
        let result = availability(containing: ["chime.wav", "clip-01.m4a", "athan_notification.mp3"])
        XCTAssertFalse(result.hasAny)
    }

    // MARK: - One asset but not the other

    func testThePlaybackFileAloneIsEnoughToOfferTheAthan() {
        // The in-app recitation works; the notification just falls back to the default chime.
        let result = availability(containing: ["athan.mp3"])
        XCTAssertTrue(result.hasPlayback)
        XCTAssertFalse(result.hasNotificationSound)
        XCTAssertTrue(result.hasAny)
    }

    func testTheNotificationFileAloneIsAlsoEnough() {
        // The regression the combined check exists for. Gating the UI on the playback file alone
        // would have hidden a toggle that still controls the notification sound — the only athan most
        // people ever actually hear, since the app is rarely open at the exact prayer minute.
        let result = availability(containing: ["athan_notification.wav"])
        XCTAssertFalse(result.hasPlayback)
        XCTAssertTrue(result.hasNotificationSound)
        XCTAssertTrue(result.hasAny, "the notification clip is an athan the user hears")
    }

    func testBothAssetsPresentIsTheFullyEquippedCase() {
        let result = availability(containing: ["athan.mp3", "athan_notification.wav"])
        XCTAssertEqual(result, AthanAudio.Availability(hasPlayback: true, hasNotificationSound: true))
        XCTAssertTrue(result.hasAny)
    }

    // MARK: - Accepted formats

    func testEveryDeclaredPlaybackFormatIsAccepted() {
        // A licensed recording can arrive as any of these, and must be recognised without conversion.
        for ext in AthanAudio.playbackExtensions {
            XCTAssertTrue(
                availability(containing: ["athan.\(ext)"]).hasPlayback,
                "athan.\(ext) should be recognised as the playback asset"
            )
        }
    }

    func testEveryDeclaredNotificationFormatIsAccepted() {
        for ext in AthanAudio.notificationExtensions {
            XCTAssertTrue(
                availability(containing: ["athan_notification.\(ext)"]).hasNotificationSound,
                "athan_notification.\(ext) should be recognised as the notification asset"
            )
        }
    }

    func testMp3IsNeverAcceptedAsANotificationSound() {
        // Not a style rule — `UNNotificationSound` does not error on an mp3, it silently plays the
        // default chime instead. That is exactly how the notification athan came to be missing before
        // commit 85abadb, and an mp3 creeping back into this list would reintroduce it invisibly.
        XCTAssertFalse(AthanAudio.notificationExtensions.contains("mp3"))
        XCTAssertFalse(availability(containing: ["athan_notification.mp3"]).hasNotificationSound)
        XCTAssertFalse(availability(containing: ["athan_notification.mp3"]).hasAny)
    }

    func testTheTwoAssetsAreLookedUpUnderDifferentNames() {
        // They are genuinely different files — different length, different format constraints — and
        // one must never be allowed to satisfy the other's lookup.
        XCTAssertNotEqual(AthanAudio.playbackResourceName, AthanAudio.notificationResourceName)
        XCTAssertFalse(availability(containing: ["athan.wav"]).hasNotificationSound)
        XCTAssertFalse(availability(containing: ["athan_notification.wav"]).hasPlayback)
    }

    // MARK: - The real bundle stays self-consistent

    func testThePlayerAndTheAvailabilityCheckNeverDisagree() {
        // Whatever this build happens to ship, `AthanPlayer` and `AthanAudio` must answer the same
        // question identically — asserted as agreement rather than as a fixed value, so it holds both
        // before and after the audio files are replaced or removed.
        //
        // Phrased across all five prayers rather than one, because availability now means "some
        // prayer has something to play". A build carrying only a Fajr recording is available, and
        // asking about Dhuhr alone would wrongly report it as empty.
        let anyPlayback = Prayer.salah.contains { AthanAudio.playbackURL(for: $0) != nil }
        let anyNotification = Prayer.salah.contains { AthanAudio.notificationSoundFilename(for: $0) != nil }
        XCTAssertEqual(anyPlayback, AthanAudio.current.hasPlayback)
        XCTAssertEqual(anyNotification, AthanAudio.current.hasNotificationSound)
    }

    @MainActor
    func testTheGateAndThePlayerReadTheSameSource() {
        XCTAssertEqual(AthanPlayer().hasBundledAudio, AthanAudio.current.hasPlayback)
    }

    func testTheNotificationFilenameCarriesAnAcceptedExtension() {
        // If something is found, the name handed to `UNNotificationSound` must be `name.ext` with an
        // extension iOS will actually play. A wrong extension does not error — it silently plays the
        // default chime, which is the failure mode this whole file exists to prevent.
        for prayer in Prayer.salah {
            guard let filename = AthanAudio.notificationSoundFilename(for: prayer) else { continue }
            let accepted = AthanAudio.notificationNames(for: prayer).flatMap { name in
                AthanAudio.notificationExtensions.map { "\(name).\($0)" }
            }
            XCTAssertTrue(accepted.contains(filename), "\(prayer.rawValue) got unexpected \(filename)")
        }
    }

    // MARK: - Fajr has its own recitation

    func testFajrPrefersItsOwnRecordingWhenBothAreBundled() {
        // The Fajr adhan includes aṣ-ṣalātu khayrun min an-nawm and the other four do not, so
        // playing the ordinary adhan at Fajr is wrong rather than merely generic.
        let names = AthanAudio.playbackNames(for: .fajr)
        XCTAssertEqual(names.first, AthanAudio.fajrPlaybackResourceName, "Fajr must try its own file first")
        XCTAssertEqual(AthanAudio.notificationNames(for: .fajr).first, AthanAudio.fajrNotificationResourceName)
    }

    func testFajrFallsBackToTheOrdinaryAdhanWhenNoFajrRecordingIsBundled() {
        // A build carrying only the general file should still sound at Fajr rather than fall silent.
        XCTAssertEqual(AthanAudio.playbackNames(for: .fajr).last, AthanAudio.playbackResourceName)
        XCTAssertEqual(AthanAudio.notificationNames(for: .fajr).last, AthanAudio.notificationResourceName)
        XCTAssertTrue(availability(containing: ["athan.mp3"]).hasPlayback)
    }

    func testTheOtherFourPrayersNeverReachForTheFajrRecording() {
        // The regression that matters in the other direction: Dhuhr must not play the Fajr adhan,
        // which would add a line that does not belong to it.
        for prayer in Prayer.salah where prayer != .fajr {
            XCTAssertEqual(
                AthanAudio.playbackNames(for: prayer), [AthanAudio.playbackResourceName],
                "\(prayer.rawValue) must consider only the ordinary adhan"
            )
            XCTAssertEqual(
                AthanAudio.notificationNames(for: prayer), [AthanAudio.notificationResourceName],
                "\(prayer.rawValue) must consider only the ordinary notification clip"
            )
        }
    }

    func testAFajrOnlyBundleStillCountsAsHavingAnAthan() {
        // Availability means "some prayer has something to play". If only the Fajr files shipped,
        // More must still offer the athan controls rather than hiding a working feature.
        let playbackOnly = availability(containing: ["athan_fajr.mp3"])
        XCTAssertTrue(playbackOnly.hasPlayback)
        XCTAssertTrue(playbackOnly.hasAny)

        let notificationOnly = availability(containing: ["athan_notification_fajr.wav"])
        XCTAssertTrue(notificationOnly.hasNotificationSound)
        XCTAssertTrue(notificationOnly.hasAny)
    }

    func testTheFourResourceNamesAreAllDistinct() {
        // Each file is a different recording or a different cut; one must never satisfy another's
        // lookup.
        let names = [
            AthanAudio.playbackResourceName,
            AthanAudio.fajrPlaybackResourceName,
            AthanAudio.notificationResourceName,
            AthanAudio.fajrNotificationResourceName
        ]
        XCTAssertEqual(Set(names).count, names.count, "resource names must be distinct: \(names)")
    }

    func testMp3IsStillRejectedForTheFajrNotificationClip() {
        // Same silent-fallback trap as the ordinary clip, on the file most people actually hear —
        // the app is rarely open at Fajr.
        XCTAssertFalse(availability(containing: ["athan_notification_fajr.mp3"]).hasNotificationSound)
    }
}
