import CoreGraphics
import SwiftUI

/// The arithmetic behind pinching the mushaf, kept out of the view so it can be tested without a
/// screen — none of this is verifiable by looking at a simulator screenshot.
///
/// **What was wrong.** The gesture set the real font size on every frame. Two faults followed from
/// the one cause. The text drifted out from under the fingers, because re-shaping every ayah changes
/// the total content height while the scroll offset stays fixed in points, and nothing anchored the
/// ayah being pinched. And it stuttered, because a full text relayout per frame is expensive —
/// more so since the Quran moved to Amiri Quran, which has far more shaping work to do than SF
/// Arabic did.
///
/// **The shape of the fix.** During the gesture nothing reflows at all: the page is transformed with
/// `scaleEffect` about the pinch's own anchor point, which is a GPU operation and cannot drift from
/// the fingers by construction. The real font size is committed once, on release.
///
/// That alone is not enough, and it is worth being explicit about why, because it is the part that
/// looks finished and is not. `scaleEffect` never touches the scroll offset, so on release the
/// reflow would leave the reader at the offset it had *before* the pinch, showing text from further
/// up the surah — the same drift, deferred to the end of the gesture instead of spread through it.
/// So the ayah under the fingers is recorded when the pinch starts and scrolled back to afterwards.
enum QuranZoom {

    /// A pinch in progress.
    struct Pinch: Equatable {
        /// What the page is currently scaled by, visually. Starts at 1.
        var magnification: CGFloat
        /// Where the fingers started, as a unit point in the reader. The `scaleEffect` anchor.
        var anchor: UnitPoint
        /// The ayah under the fingers when the pinch began, if one could be identified.
        var ayah: Int?
    }

    /// Where to scroll once the new font size has reflowed the page.
    struct Reanchor: Equatable {
        var ayah: Int
        /// The fingers' height down the reader, reused as the scroll anchor.
        ///
        /// An approximation worth naming. `scrollTo(_:anchor:)` applies one unit point to both the
        /// row and the container, so it can align the row's own 40%-down point with the viewport's
        /// 40%-down point but cannot put the row's *top* at 40% of the viewport. For an ayah
        /// shorter than the screen the difference is imperceptible; for one of the long ayahs of
        /// Al-Baqarah it can be most of a screen. The ayah is the right ayah, which is what was
        /// asked for, but the line within it may not be the line that was under the fingers.
        var unitY: CGFloat
    }

    /// The visual magnification to draw at, clamped so the page cannot be pinched visibly past a
    /// size it would refuse to keep.
    ///
    /// Clamped on the *resulting* scale rather than on the gesture, because the gesture's
    /// magnification is relative to wherever the text already was: at scale 1.6 of a 2.0 maximum,
    /// a two-finger spread of 2x has to stop at 1.25 and not at 2.
    static func magnification(
        base: Double,
        raw: CGFloat,
        minimum: Double = QuranPreferences.minimumFontScale,
        maximum: Double = QuranPreferences.maximumFontScale
    ) -> CGFloat {
        guard base > 0 else { return 1 }
        let target = min(max(base * Double(raw), minimum), maximum)
        return CGFloat(target / base)
    }

    /// The font scale to store when the fingers lift. Same clamp as the options sheet's slider, so
    /// the two controls cannot disagree about how large the text may get.
    static func committedScale(
        base: Double,
        raw: CGFloat,
        minimum: Double = QuranPreferences.minimumFontScale,
        maximum: Double = QuranPreferences.maximumFontScale
    ) -> Double {
        min(max(base * Double(raw), minimum), maximum)
    }

    /// Which ayah sits under a given height in the reader.
    ///
    /// Containment first, because that is the honest answer when the fingers are inside a row.
    /// Falling back to the nearest row matters more than it looks: the fingers can legitimately land
    /// on the surah header, the fallback notice, the attribution footer or the padding between rows,
    /// and in every one of those cases the reader would rather return to the closest ayah than to
    /// nothing at all. Returning nil only when there are no rows to choose from keeps the caller's
    /// optional meaningful rather than routine.
    static func ayah(at y: CGFloat, in frames: [Int: CGRect]) -> Int? {
        if let containing = frames.first(where: { $0.value.minY <= y && y < $0.value.maxY }) {
            return containing.key
        }
        return frames.min { lhs, rhs in
            distance(from: y, to: lhs.value) < distance(from: y, to: rhs.value)
        }?.key
    }

    private static func distance(from y: CGFloat, to frame: CGRect) -> CGFloat {
        if y < frame.minY { return frame.minY - y }
        if y >= frame.maxY { return y - frame.maxY }
        return 0
    }
}

/// Collects each ayah row's frame so the pinch can tell which one the fingers are on.
///
/// A preference rather than state written from a `GeometryReader`'s body: writing state during
/// layout is what produces "Modifying state during view update" and an undefined render.
struct AyahFramePreference: PreferenceKey {
    static let defaultValue: [Int: CGRect] = [:]

    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Reports this row's frame in the reader's coordinate space, keyed by ayah number.
    func reportingAyahFrame(_ id: Int, in space: String) -> some View {
        background(
            GeometryReader { geometry in
                Color.clear.preference(
                    key: AyahFramePreference.self,
                    value: [id: geometry.frame(in: .named(space))]
                )
            }
        )
    }
}
