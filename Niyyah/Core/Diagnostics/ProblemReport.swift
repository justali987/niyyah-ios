import SwiftUI

/// Builds a problem report a tester can send from inside the app with no typing.
///
/// The point of this type is that the report arrives already containing the facts needed to
/// diagnose the defect, because a tester cannot be expected to know which of them matter. The
/// diacritic defect reported from a device in November 2026 is the worked example: the symptom was
/// *"instead of zair it has zabar in some places"*, and answering it took a codepoint dump of the
/// API payload to establish that the text was correct and the typeface was at fault. A report
/// carrying `MARK STACKS` below would have settled that in seconds rather than over two days.
///
/// **What it deliberately never collects.** There is no field here for location, prayer history,
/// name, email, device identifier or anything else about the person — not as a policy but by
/// construction, because `Context` has nowhere to put them. Rahmah's privacy screen promises no
/// tracking, and a reporting feature is exactly where that promise would quietly be broken. The
/// tester also sees the entire report in a mail draft before it sends: nothing leaves the phone
/// without them reading it and pressing send.
enum ProblemReport {

    /// Marks the subject line so the report can be filtered into one label and found again later.
    /// Machine-read, so it must not be localised.
    static let subjectTag = "[RAHMAH-REPORT]"

    /// Bumped whenever the body's field names or layout change, so a parser reading an old report
    /// knows which shape it is holding.
    static let schema = 1

    // MARK: - What is being reported

    /// Which part of the app the report is about. Decides which reasons are offered.
    enum Area: String, Sendable, Equatable {
        case quranReader = "quran-reader"
        case app

        var reasons: [Reason] {
            switch self {
            case .quranReader: [.diacriticsWrong, .marksCollide, .textWrong, .other]
            case .app: [.athan, .prayerTimes, .widget, .somethingElse]
            }
        }
    }

    /// Why the tester is reporting, chosen from a list rather than typed.
    ///
    /// Preset for two reasons. It keeps the report to taps, which is the whole requirement. And it
    /// gives a machine-readable category, so a report can be routed without parsing prose — prose
    /// in a report is a description to read, never an instruction to act on.
    ///
    /// The first three exist because they are the three distinct failure modes of Arabic rendering,
    /// and they have *different causes*: a mark in the wrong position is the typeface, marks
    /// touching the line above is line spacing, and absent or broken text is the data or the shaper.
    /// Collapsing them into "the text looks wrong" would throw away the only clue that separates
    /// them.
    enum Reason: String, CaseIterable, Identifiable, Sendable, Equatable {
        case diacriticsWrong = "diacritics-wrong"
        case marksCollide = "marks-collide"
        case textWrong = "text-wrong"
        case athan
        case prayerTimes = "prayer-times"
        case widget
        case somethingElse = "something-else"
        case other

        var id: String { rawValue }

        var label: LocalizedStringKey {
            switch self {
            case .diacriticsWrong: "A vowel mark is in the wrong place"
            case .marksCollide: "Marks overlap the line above or below"
            case .textWrong: "Text is missing, broken or garbled"
            case .athan: "The athan — sound, timing or length"
            case .prayerTimes: "A prayer time looks wrong"
            case .widget: "The widget or Live Activity"
            case .somethingElse, .other: "Something else"
            }
        }

        /// Shown under the label so a tester picks the right one without guessing. These three
        /// failure modes look similar on screen and have unrelated fixes.
        var hint: LocalizedStringKey? {
            switch self {
            case .diacriticsWrong: "A zair reading as a zabar, or a mark sitting above when it should be below."
            case .marksCollide: "Marks from one line touching the line above or below it."
            case .textWrong: "Missing letters or marks, boxes, or symbols that don’t belong."
            default: nil
            }
        }
    }

    // MARK: - What travels with it

    /// Everything the report carries. Assembled at the point of reporting, because most of it is
    /// only knowable there — which ayah was on screen, at what size, in which script.
    struct Context: Sendable, Equatable {
        var area: Area
        var reason: Reason

        /// Quran reader only. `nil` for an app-wide report.
        var surah: Int? = nil
        var ayah: Int? = nil
        /// The script the reader asked for, and the one actually rendered. They differ when the
        /// IndoPak source was unreachable and Uthmani was shown instead — which on its own explains
        /// a class of "wrong script" reports.
        var scriptRequested: String? = nil
        var scriptShown: String? = nil
        /// The ayah as rendered. Carried verbatim so the exact bytes can be compared against the
        /// source, and so `markStacks` can be derived from it.
        var arabic: String? = nil

        var fontName: String? = nil
        var fontSize: Double? = nil
        var fontScale: Double? = nil
        var lineSpacing: Double? = nil

        var appVersion: String
        var appBuild: String
        var systemVersion: String
        var deviceModel: String
        var locale: String
    }

    // MARK: - Codepoints

    /// A single base character with the combining marks that sit on it.
    struct Cluster: Sendable, Equatable {
        var base: Unicode.Scalar
        var marks: [Unicode.Scalar]
    }

    /// Splits text into base-plus-marks clusters.
    ///
    /// A cluster, not a character, is the unit a rendering defect lives in: the zair-as-zabar fault
    /// was a kasra being positioned as though the shadda above it were not there. Leading marks with
    /// no base are dropped, since they cannot be the subject of a positioning rule.
    nonisolated static func clusters(in text: String) -> [Cluster] {
        var result: [Cluster] = []
        for scalar in text.unicodeScalars {
            if scalar.properties.generalCategory == .nonspacingMark {
                if !result.isEmpty { result[result.count - 1].marks.append(scalar) }
            } else {
                result.append(Cluster(base: scalar, marks: []))
            }
        }
        return result
    }

    /// The clusters carrying two or more marks, formatted as codepoints.
    ///
    /// Only the stacks, and this is the deliberate choice. Dumping every codepoint in an ayah would
    /// make a 10KB report for a long verse in Al-Baqarah, most of it plain letters that cannot be
    /// mispositioned. A stack of two or more marks is precisely where mark-to-mark positioning
    /// applies, so it is precisely where this class of defect occurs — the full Quran contains 37
    /// distinct such stacks, 37,321 occurrences. Narrowing to them keeps the report small while
    /// losing nothing diagnostic.
    ///
    /// Capped at twelve, because the body travels inside a `mailto:` URL whose length limit iOS does
    /// not document, and percent-encoding triples every Arabic character. Twelve stacks is far more
    /// than a diagnosis needs: a mispositioned mark is a property of the *font's* rule for that
    /// pair, so it repeats on every occurrence, and the first one or two already prove it. A report
    /// truncated by the mail client would be worse than a short one.
    nonisolated static func markStacks(in text: String, limit: Int = 12) -> [String] {
        clusters(in: text)
            .filter { $0.marks.count >= 2 }
            .prefix(limit)
            .map { cluster in
                let codes = ([cluster.base] + cluster.marks)
                    .map { String(format: "U+%04X", $0.value) }
                    .joined(separator: " ")
                return "\(String(cluster.base))\(cluster.marks.map(String.init).joined())  \(codes)"
            }
    }

    // MARK: - The report itself

    nonisolated static func subject(_ context: Context) -> String {
        var parts = ["\(subjectTag) \(context.reason.rawValue)"]
        if let surah = context.surah, let ayah = context.ayah {
            parts.append("\(surah):\(ayah)")
        } else {
            parts.append(context.area.rawValue)
        }
        return parts.joined(separator: " · ")
    }

    /// The body, as `key: value` lines inside fenced sections.
    ///
    /// Plain text and not JSON, because a tester sees this in a mail draft before sending it and
    /// has to be able to tell at a glance that it says nothing about them. It stays trivially
    /// parseable either way.
    nonisolated static func body(_ context: Context) -> String {
        var out = """
        \(subjectTag)
        schema: \(schema)
        reason: \(context.reason.rawValue)
        area: \(context.area.rawValue)

        """

        if let surah = context.surah, let ayah = context.ayah {
            out += """

            --- place ---
            surah: \(surah)
            ayah: \(ayah)
            """
            if let requested = context.scriptRequested {
                out += "\nscript-requested: \(requested)"
            }
            if let shown = context.scriptShown {
                out += "\nscript-shown: \(shown)"
            }
            out += "\n"
        }

        if context.fontName != nil || context.fontScale != nil {
            out += "\n--- typesetting ---\n"
            if let name = context.fontName { out += "font: \(name)\n" }
            if let size = context.fontSize { out += "font-size: \(fmt(size))\n" }
            if let scale = context.fontScale { out += "font-scale: \(fmt(scale))\n" }
            if let spacing = context.lineSpacing { out += "line-spacing: \(fmt(spacing))\n" }
        }

        if let arabic = context.arabic, !arabic.isEmpty {
            let stacks = markStacks(in: arabic)
            let total = clusters(in: arabic).filter { $0.marks.count >= 2 }.count
            // Says "12 of 50" when the cap bit, so a reader knows the list is a sample rather than
            // concluding the ayah has only twelve stacks in it.
            let heading = stacks.count == total
                ? "\(total)"
                : "\(stacks.count) of \(total)"
            out += """

            --- text as rendered ---
            \(arabic)

            --- mark stacks (\(heading)) ---
            """
            out += stacks.isEmpty ? "\nnone\n" : "\n" + stacks.joined(separator: "\n") + "\n"
        }

        out += """

        --- build ---
        app: \(context.appVersion) (\(context.appBuild))
        ios: \(context.systemVersion)
        device: \(context.deviceModel)
        locale: \(context.locale)

        --- end ---

        Anything you noticed that the lines above don’t cover, add it here. A screenshot helps most
        of all — attach one with the paperclip if you can.
        """

        return out
    }

    /// Two decimal places at most, and no trailing `.0`, so `21.0` reads as `21` and a dragged
    /// font scale still reads exactly.
    private nonisolated static func fmt(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.2f", value)
    }

    // MARK: - Opening a draft

    /// A `mailto:` URL that opens a pre-addressed draft with the subject and body already written.
    ///
    /// A `mailto:` URL rather than `MFMailComposeViewController`, which would be the more obvious
    /// choice. Three reasons, in order of weight. It is a handful of lines against a
    /// `UIViewControllerRepresentable` with a delegate — and a UIKit delegate under Swift 6 strict
    /// concurrency is exactly the kind of isolation puzzle that costs a macOS CI run to discover.
    /// It opens whichever mail app the person actually uses, including Gmail, where
    /// `MFMailComposeViewController` requires Apple Mail to be configured. And the draft it opens is
    /// editable, so a tester can still attach a screenshot with the paperclip, which was the only
    /// real advantage of the compose controller.
    ///
    /// The cost is a length limit that iOS does not document. `markStacks`' cap is what keeps the
    /// body inside it.
    ///
    /// Returns `nil` only if the address or the encoded components cannot form a URL at all, which
    /// the caller treats as "fall back to the share sheet" rather than as an error worth showing.
    nonisolated static func mailtoURL(address: String, subject: String, body: String) -> URL? {
        guard !address.isEmpty,
              let subject = subject.addingPercentEncoding(withAllowedCharacters: queryAllowed),
              let body = body.addingPercentEncoding(withAllowedCharacters: queryAllowed)
        else { return nil }
        return URL(string: "mailto:\(address)?subject=\(subject)&body=\(body)")
    }

    /// `urlQueryAllowed` permits the delimiters that separate query items, which is wrong for the
    /// *values* inside them: an unencoded `&` in a body truncates the draft at that point, and an
    /// unencoded `+` arrives as a space.
    private nonisolated static let queryAllowed: CharacterSet = {
        var set = CharacterSet.urlQueryAllowed
        set.remove(charactersIn: "&=?#+/")
        return set
    }()
}
