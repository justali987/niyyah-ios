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
        XCTAssertEqual(AthanAudio.playbackURL != nil, AthanAudio.current.hasPlayback)
        XCTAssertEqual(AthanAudio.notificationSoundFilename != nil, AthanAudio.current.hasNotificationSound)
    }

    @MainActor
    func testTheGateAndThePlayerReadTheSameSource() {
        XCTAssertEqual(AthanPlayer().hasBundledAudio, AthanAudio.current.hasPlayback)
    }

    func testTheNotificationFilenameCarriesAnAcceptedExtension() {
        // If something is found, the name handed to `UNNotificationSound` must be `name.ext` with an
        // extension iOS will actually play.
        guard let filename = AthanAudio.notificationSoundFilename else { return } // nothing bundled
        XCTAssertTrue(filename.hasPrefix(AthanAudio.notificationResourceName + "."))
        let ext = String(filename.dropFirst(AthanAudio.notificationResourceName.count + 1))
        XCTAssertTrue(AthanAudio.notificationExtensions.contains(ext), "unexpected extension \(ext)")
    }
}
