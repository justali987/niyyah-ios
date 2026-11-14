import SwiftUI
import XCTest
@testable import Niyyah

/// Tests for the pinch arithmetic in the Quran reader.
///
/// Reported from a device: *"while zooming the zoom shouldnt move away frm the pinch location. It
/// should stick to the same ayah an be very smooth to pinch in or out."* Both halves of that came
/// from one cause — the gesture set the real font size on every frame, so every frame re-shaped and
/// re-wrapped every visible ayah. That is slow, and it changes the content height while the scroll
/// offset stays fixed in points, so the text slides out from under the fingers.
///
/// Nothing here can prove the gesture *feels* smooth; that needs a device. What it can pin is the
/// arithmetic that decides what the gesture does, which is otherwise only checkable by pinching.
final class QuranZoomTests: XCTestCase {

    // MARK: - Clamping, measured on the result rather than the gesture

    func testAPinchThatWouldExceedTheMaximumStopsAtTheMaximum() {
        // The subtle one. The gesture's magnification is relative to wherever the text already is,
        // so at 1.6 of a 2.0 ceiling a two-finger spread of 2x may only grow the page by 1.25.
        // Clamping the gesture instead of the result would let the page visibly overshoot a size it
        // refuses to keep, and then snap back when the fingers lift.
        let magnification = QuranZoom.magnification(base: 1.6, raw: 2.0, minimum: 0.8, maximum: 2.0)
        XCTAssertEqual(magnification, 1.25, accuracy: 0.0001)
        XCTAssertEqual(QuranZoom.committedScale(base: 1.6, raw: 2.0, minimum: 0.8, maximum: 2.0), 2.0)
    }

    func testAPinchThatWouldGoBelowTheMinimumStopsAtTheMinimum() {
        let magnification = QuranZoom.magnification(base: 1.0, raw: 0.1, minimum: 0.8, maximum: 2.0)
        XCTAssertEqual(magnification, 0.8, accuracy: 0.0001)
        XCTAssertEqual(QuranZoom.committedScale(base: 1.0, raw: 0.1, minimum: 0.8, maximum: 2.0), 0.8)
    }

    func testAnUntouchedPinchChangesNothing() {
        XCTAssertEqual(QuranZoom.magnification(base: 1.2, raw: 1.0, minimum: 0.8, maximum: 2.0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(QuranZoom.committedScale(base: 1.2, raw: 1.0, minimum: 0.8, maximum: 2.0), 1.2, accuracy: 0.0001)
    }

    func testTheVisibleScaleAndTheCommittedScaleAlwaysAgree() {
        // The property that matters at the end of a pinch: whatever was on screen at the moment the
        // fingers lifted is the size that gets stored. If these two drifted apart the page would
        // jump on release, which is exactly the complaint.
        for base in [0.8, 1.0, 1.35, 2.0] {
            for raw in [0.2, 0.75, 1.0, 1.4, 3.0] {
                let shown = base * Double(QuranZoom.magnification(base: base, raw: CGFloat(raw), minimum: 0.8, maximum: 2.0))
                let stored = QuranZoom.committedScale(base: base, raw: CGFloat(raw), minimum: 0.8, maximum: 2.0)
                XCTAssertEqual(shown, stored, accuracy: 0.0001, "base \(base), raw \(raw)")
            }
        }
    }

    func testAZeroBaseCannotProduceAnInfiniteMagnification() {
        // Defensive: a stored scale of zero should never happen, and dividing by it would blank the
        // page rather than fail loudly.
        XCTAssertEqual(QuranZoom.magnification(base: 0, raw: 2, minimum: 0.8, maximum: 2.0), 1)
    }

    // MARK: - Which ayah the fingers are on

    private let frames: [Int: CGRect] = [
        1: CGRect(x: 0, y: 0, width: 390, height: 100),
        2: CGRect(x: 0, y: 100, width: 390, height: 100),
        3: CGRect(x: 0, y: 200, width: 390, height: 100),
    ]

    func testTheAyahUnderTheFingersIsTheOneReturned() {
        XCTAssertEqual(QuranZoom.ayah(at: 50, in: frames), 1)
        XCTAssertEqual(QuranZoom.ayah(at: 150, in: frames), 2)
        XCTAssertEqual(QuranZoom.ayah(at: 250, in: frames), 3)
    }

    func testRowBoundariesBelongToTheRowBelow() {
        // Half-open ranges, so no height can be claimed by two ayahs at once.
        XCTAssertEqual(QuranZoom.ayah(at: 100, in: frames), 2)
        XCTAssertEqual(QuranZoom.ayah(at: 99.99, in: frames), 1)
    }

    func testFingersOffTheAyahsFallBackToTheNearestOne() {
        // The fingers can land on the surah header, the IndoPak fallback notice, the attribution
        // footer, or the padding between rows. In every one of those the reader would rather return
        // to the closest ayah than refuse to re-anchor at all.
        XCTAssertEqual(QuranZoom.ayah(at: -500, in: frames), 1, "above the first ayah")
        XCTAssertEqual(QuranZoom.ayah(at: 5000, in: frames), 3, "below the last ayah")
    }

    func testAnEmptyPageAnchorsToNothing() {
        // Distinct from the fallback above: with no rows there is genuinely no answer, and the
        // caller skips re-anchoring rather than scrolling somewhere arbitrary.
        XCTAssertNil(QuranZoom.ayah(at: 100, in: [:]))
    }

    // MARK: - A pinch from start to finish

    func testAPinchRecordsTheAyahItStartedOnAndKeepsItWhileTheScaleChanges() {
        // The ayah is captured on the first frame and must not be recomputed as the page grows:
        // during the gesture the page is transformed, so the frames collected at the old size no
        // longer describe what is on screen, and re-reading them would anchor to the wrong ayah.
        var pinch = QuranZoom.Pinch(
            magnification: 1,
            anchor: UnitPoint(x: 0.5, y: 0.25),
            ayah: QuranZoom.ayah(at: 150, in: frames)
        )
        XCTAssertEqual(pinch.ayah, 2)

        pinch.magnification = QuranZoom.magnification(base: 1.0, raw: 1.8, minimum: 0.8, maximum: 2.0)
        XCTAssertEqual(pinch.ayah, 2, "the anchored ayah must survive the whole gesture")

        let reanchor = QuranZoom.Reanchor(ayah: pinch.ayah!, unitY: pinch.anchor.y)
        XCTAssertEqual(reanchor.ayah, 2)
        XCTAssertEqual(reanchor.unitY, 0.25, accuracy: 0.0001)
    }
}
