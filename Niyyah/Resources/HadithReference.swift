import SwiftUI

/// An authentic hadith citation: Arabic text, English translation, and the exact source reference
/// (collection + number). Used wherever Niyyah grounds guidance in a hadith rather than app-authored
/// wording — every instance must carry a verifiable citation; see README §Islamic content.
struct HadithReference: Identifiable, Sendable {
    let id: String
    let arabic: String
    let translation: LocalizedStringResource
    let citation: LocalizedStringResource
}
