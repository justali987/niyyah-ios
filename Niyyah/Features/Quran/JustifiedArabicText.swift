import SwiftUI
import UIKit

/// Arabic set as a justified, right-to-left block.
///
/// **Why this exists at all.** SwiftUI cannot justify text. `multilineTextAlignment` offers
/// `.leading`, `.center` and `.trailing` and nothing else, and a mushaf page is justified — the
/// right and left edges both straight. So mushaf mode needs TextKit, which means a
/// `UIViewRepresentable`, which is why this file is here and why nothing else in the reader is.
///
/// **An honest limit.** iOS justifies by stretching the **spaces** between words. A printed mushaf
/// justifies by stretching the **letters** — kashida — which is why its lines look even rather than
/// gappy. DigitalKhatt can genuinely do the latter: that is the point of the font, and the point of
/// the paper behind it. But the machinery lives in a fork of HarfBuzz that CoreText does not use, so
/// it is not available to a view like this one. The documented way to get it is to run that fork at
/// build time and ship the per-line stretch decisions, which is a larger piece of work and a
/// separate decision (`docs/family-content-credits.md`). Until then: justified by whitespace, which
/// is closer to a mushaf than a ragged edge and further from one than print.
///
/// **Why a `UITextView` and not a `UILabel`.** The text can be a whole surah, selection is worth
/// having in scripture, and `UILabel` has no text container to configure. Scrolling is disabled so
/// that it lays out at its intrinsic height inside SwiftUI's own scroll view, rather than becoming a
/// scroll view inside a scroll view.
struct JustifiedArabicText: UIViewRepresentable {

    let attributed: NSAttributedString

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isScrollEnabled = false
        view.isEditable = false
        // Selectable, because someone reading scripture may want to copy an ayah. Editing is off, so
        // this costs nothing but the long-press.
        view.isSelectable = true
        view.backgroundColor = .clear
        // A UITextView carries inset and padding a Text does not, and leaving them in would make the
        // mushaf page sit inconsistently against every other row in the reader.
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.semanticContentAttribute = .forceRightToLeft
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        view.attributedText = attributed
        // The intrinsic height depends on the text, and a UITextView does not always tell SwiftUI
        // that on its own when the string changes underneath it.
        view.invalidateIntrinsicContentSize()
    }

    /// Reports the height the text needs at the width SwiftUI is offering.
    ///
    /// Without this the view collapses or overflows, because a non-scrolling `UITextView` has no
    /// useful intrinsic width and SwiftUI has no way to ask it "how tall at this width?".
    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: UITextView,
        context: Context
    ) -> CGSize? {
        guard let width = proposal.width, width > 0, width < .greatestFiniteMagnitude else {
            return nil
        }
        let fitted = uiView.sizeThatFits(
            CGSize(width: width, height: .greatestFiniteMagnitude)
        )
        return CGSize(width: width, height: ceil(fitted.height))
    }
}

/// Builds the attributed string for a flowing mushaf page.
///
/// Separated from the view so the run-to-attribute mapping is readable on its own, and so the view
/// stays the thin wrapper it should be. The run model it consumes comes from `MushafText`, which is
/// in `NiyyahKit` and tested without UIKit.
@MainActor
enum MushafPageRenderer {

    /// Resolved fonts, kept because resolving them was measurably expensive.
    ///
    /// `UIFont(name:size:)` is a lookup by family name, not a free accessor, and Al-Baqara asks for
    /// one **1,143 times** per rebuild — once per run. Two entries answer every one of those asks,
    /// because a page uses at most two faces and one size.
    ///
    /// `@MainActor` rather than a lock: every caller is a SwiftUI view body, which is already on the
    /// main actor, so isolation is free here and a lock would not be.
    private static var fonts: [String: UIFont] = [:]

    private static func font(_ face: String, size: CGFloat) -> UIFont {
        let key = "\(face)|\(size)"
        if let cached = fonts[key] { return cached }
        let resolved = UIFont(name: face, size: size) ?? .systemFont(ofSize: size)
        fonts[key] = resolved
        return resolved
    }


    /// Sets each run in its own face, then applies one paragraph style over the block.
    ///
    /// The per-run font is the reason this cannot be a single `Text`: Hud 11:41 and Yusuf 12:11 are
    /// set in Amiri Quran because the mushaf face lacks a mark each (`MushafFont`), and an
    /// `NSAttributedString` is how one block of text carries two faces without the system guessing.
    ///
    /// A missing family falls back to the system font **for that run only**, and deliberately not
    /// silently: `MushafFontTests` asserts both families are registered, so a fallback here means a
    /// test is already failing.
    static func block(
        _ runs: [MushafRun],
        size: CGFloat,
        lineSpacing: CGFloat,
        color: UIColor
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()

        for run in runs {
            result.append(NSAttributedString(
                string: run.text,
                attributes: [.font: font(run.face, size: size), .foregroundColor: color]
            ))
        }

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .justified
        // Set explicitly rather than inferred from the text. Inference reads the first strong
        // directional character, and a page that happened to begin with a rosette or a digit would
        // lay out left-to-right — the same class of inversion that caught the surah list.
        paragraph.baseWritingDirection = .rightToLeft
        paragraph.lineSpacing = lineSpacing
        // Arabic has no hyphenation to fall back on, and a long word with nowhere to break would
        // otherwise be clipped rather than wrapped.
        paragraph.lineBreakMode = .byWordWrapping

        result.addAttribute(
            .paragraphStyle,
            value: paragraph,
            range: NSRange(location: 0, length: result.length)
        )
        return result
    }
}
