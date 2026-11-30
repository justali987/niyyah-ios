import Foundation

/// The waqf (pause) signs, and the rule for attaching them to a word.
///
/// **The defect this exists to fix.** Reported from a device: the pause marks between ayahs "aren't
/// appearing centred in the line, instead they appear below the lines." They were, and the cause is
/// two measurements that only make sense together.
///
/// First, the edition hands these marks over as **their own space-separated token**. Al-Baqara 2:2
/// arrives as nine tokens and two of them are nothing but a mark — a space, `U+06DB`, a space. Across
/// the whole Uthmani edition that happens **4,364 times, in 2,640 of 6,236 ayahs**.
///
/// Second, the fonts give those glyphs **no width at all**. Measured from `hmtx`: every one of
/// `U+06D6`–`U+06DC` has an advance of zero in Amiri Quran, exactly like a fatha or a sukun. Their
/// height does not come from the outline; it comes from GPOS mark-to-base anchoring, which lifts the
/// mark onto the letter beneath it.
///
/// Put together, the behaviour is forced: there is no letter beneath, so no anchor applies, so the
/// glyph is drawn at the pen origin — on the baseline — instead of raised above a word. And because
/// it is its own token, the layout engine treats it as a separate word and can wrap it onto a line by
/// itself.
///
/// **The fix is one space.** Delete the space *before* the mark so it attaches to the final letter of
/// the preceding word. It then has a base, GPOS lifts it, and it sits where a mushaf puts it. No
/// letter, vowel or pause sign is added, removed, reordered or respelled — only a word boundary
/// moves, which is typesetting rather than text. `WaqfMarksTests` asserts exactly that by comparing
/// the scalar sequences with all spaces removed.
///
/// **What is deliberately left alone**, because the same measurement says to leave it:
///
/// | Marker | Advance in Amiri Quran | Standalone occurrences | Joined? |
/// |---|---|---|---|
/// | `U+06D6`–`U+06DC` pause signs | **0** | 4,364 | yes |
/// | `U+06DD` end of ayah | 1279 (127.9% em) | never appears in the text | n/a |
/// | `U+06DE` start of rub el hizb | 652 (65.2% em) | 199 | **no** |
/// | `U+06E9` place of sajdah | 671 (67.1% em) | 15 | **no** |
///
/// Rub el hizb and the sajdah sign are **spacing** glyphs. They are drawn to stand between words and
/// they render correctly where they are; attaching them to a word would push a decorative symbol
/// onto the text and would be a new defect rather than a fix. The rule here is not "join anything
/// that looks like a mark" — it is "join the marks the font cannot place on their own".
///
/// **One honest wrinkle.** Which marks are zero-width is a property of the *font*, and this operates
/// on *text* long before a face is chosen — the reader can switch script or turn on mushaf mode
/// afterwards. `U+06D9` is zero-width in Amiri Quran but a 291-unit spacing glyph in DigitalKhatt New
/// Madina, so joining it is right for one face and merely tight for the other. The set below is the
/// union of what any bundled face cannot place, because a mark drawn on the baseline is a content
/// error and a mark set a little close to its word is not.
public enum WaqfMarks {

    /// `U+06D6`–`U+06DC`: the seven pause signs that arrive as standalone tokens and that the fonts
    /// give no width.
    ///
    /// The range stops deliberately at `U+06DC` and does not reach `U+06DD`. That next codepoint is
    /// the end-of-ayah rosette, the one Quranic mark in these fonts with a real advance, and it is
    /// also the one `MushafText` inserts on purpose. Extending the range by one would make this
    /// function eat the rosettes.
    public static let pauseSigns: ClosedRange<UInt32> = 0x06D6...0x06DC

    public static func isPauseSign(_ scalar: Unicode.Scalar) -> Bool {
        pauseSigns.contains(scalar.value)
    }

    /// Whether a space-separated token is nothing but pause signs.
    public static func isStandaloneMark(_ token: some StringProtocol) -> Bool {
        !token.isEmpty && token.unicodeScalars.allSatisfy(isPauseSign)
    }

    /// Attaches every standalone pause sign to the word before it.
    ///
    /// Idempotent by construction: once a mark has been joined it is no longer its own token, so a
    /// second pass finds nothing to do. That matters because this text is cached and can pass through
    /// here more than once.
    ///
    /// A mark with no preceding word — which the editions do not currently produce, but which an
    /// ayah could begin with after `Basmala.stripped` has removed a prefix — is left as its own
    /// token. Attaching it to nothing is not possible, and silently deleting it would be editing the
    /// Quran to tidy an edge case.
    public static func joined(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: isPauseSign) else { return text }

        var tokens: [String] = []
        for token in text.split(separator: " ", omittingEmptySubsequences: false) {
            if isStandaloneMark(token), let previous = tokens.indices.last, !tokens[previous].isEmpty {
                tokens[previous] += token
            } else {
                tokens.append(String(token))
            }
        }
        return tokens.joined(separator: " ")
    }
}
