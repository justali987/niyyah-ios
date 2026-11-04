import XCTest
@testable import Niyyah

/// Tests that every photograph the app asks for is actually in the bundle, and that the one removed
/// for rights reasons stays removed.
///
/// Both card components degrade gracefully when a file is missing — `PhotoBackedCard` draws a
/// photoless treatment, `PhotoHeaderCard` draws no strip. That is good behaviour and also the reason
/// this file is needed: a renamed or deleted asset produces a quietly plainer card, never an error,
/// so nothing at build time would catch it.
final class BundledPhotoTests: XCTestCase {

    private func isBundled(_ name: String) -> Bool {
        Bundle.main.url(forResource: name, withExtension: "jpg") != nil
    }

    // MARK: - Nothing dangles

    func testEveryRamadanCardPhotoIsBundled() {
        for card in SampleContent.ramadanCards {
            guard let name = card.photoAssetName else { continue } // photoless by design
            XCTAssertTrue(isBundled(name), "Ramadan card \(card.id) references missing \(name).jpg")
        }
    }

    func testEveryHadithPhotoIsBundled() {
        let hadith = [
            HadithLibrary.intention,
            HadithLibrary.hasteningToPrayer,
            HadithLibrary.comfortUsWithPrayer,
            HadithLibrary.loveForYourBrother,
            HadithLibrary.speakGoodOrBeSilent
        ]
        for reference in hadith {
            guard let name = reference.photoAssetName else { continue }
            XCTAssertTrue(isBundled(name), "hadith \(reference.id) references missing \(name).jpg")
        }
    }

    // MARK: - The removed photograph stays removed

    func testTheClaspedHandsPhotographIsNotBundled() {
        // Removed on 2026-11-04. Every other bundled photograph is landscape or architecture, which
        // carries no personality rights; this one showed two pairs of clasped human hands. The
        // Unsplash License recorded for these images grants no rights over identifiable people, so
        // shipping it would have rested on an assumption nobody had checked.
        //
        // Pinned rather than merely deleted because the file is easy to restore by accident — the
        // card it belonged to still exists and still reads well, just without a photograph.
        XCTAssertFalse(isBundled("ramadan_small_acts"), "the clasped-hands photo must not return")
    }

    func testTheSmallActsCardSurvivesWithoutItsPhotograph() {
        // Removing an asset must not remove the content it sat behind. The words are the card.
        let smallActs = SampleContent.ramadanCards.first { $0.id == 3 }
        XCTAssertNotNil(smallActs, "the Small acts card must still exist")
        XCTAssertNil(smallActs?.photoAssetName, "and must declare itself photoless rather than dangle")
    }

    // MARK: - No orphans

    func testNoBundledPhotographIsUnreferenced() {
        // The other direction: a photograph nobody asks for is dead weight in the bundle and, more
        // to the point, an asset whose provenance still has to be defended for no benefit.
        let referenced = Set(
            SampleContent.ramadanCards.compactMap(\.photoAssetName)
                + [
                    HadithLibrary.intention,
                    HadithLibrary.hasteningToPrayer,
                    HadithLibrary.comfortUsWithPrayer,
                    HadithLibrary.loveForYourBrother,
                    HadithLibrary.speakGoodOrBeSilent
                ].compactMap(\.photoAssetName)
        )

        let bundled = Set(
            (Bundle.main.urls(forResourcesWithExtension: "jpg", subdirectory: nil) ?? [])
                .map { $0.deletingPathExtension().lastPathComponent }
        )

        // Only assert over the photo set this app owns: a dependency could bundle its own JPEGs.
        let ours = bundled.filter { $0.hasPrefix("hadith_") || $0.hasPrefix("ramadan_") }
        XCTAssertEqual(ours.subtracting(referenced), [], "bundled but referenced by nothing")
    }
}
