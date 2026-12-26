import Foundation

/// Wraps every Al Quran Cloud API response — `{code, status, data}`.
struct QuranAPIResponse<T: Decodable>: Decodable {
    let code: Int
    let status: String
    let data: T
}

/// One row in the 114-surah list.
struct SurahSummary: Codable, Identifiable, Sendable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let numberOfAyahs: Int
    let revelationType: String
    var id: Int { number }
}

/// Raw shape of one edition's surah payload (Arabic text, a translation, or an audio recitation all
/// share this shape — only `ayahs[].text`/`.audio` differ in meaning per edition).
struct SurahEditionDTO: Decodable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let ayahs: [AyahDTO]
}

struct AyahDTO: Decodable {
    let number: Int
    let numberInSurah: Int
    let text: String
    let audio: String?
}

/// One ayah, ready to display: Arabic, an English translation, and (when available) a recitation URL.
struct AyahDisplay: Identifiable, Sendable {
    let id: Int
    let arabic: String
    let translation: String
    let audioURL: URL?
}

/// A fully assembled surah — Arabic + translation + audio merged from the three parallel editions
/// fetched together, with the Arabic optionally replaced by the IndoPak script. See
/// `QuranService.surahDetail(number:script:)`.
struct SurahDetail: Sendable {
    let number: Int
    let arabicName: String
    let englishName: String
    let englishNameTranslation: String
    let ayahs: [AyahDisplay]
    /// The script actually rendered, which is not always the one asked for: if the IndoPak source is
    /// unreachable the reader falls back to Uthmani. Carried on the result so the screen can say so.
    /// Silently serving a different script than the one selected reads to the user as a broken toggle.
    let scriptShown: QuranScript

    /// Whether to print the Basmala as its own line above the first ayah.
    ///
    /// Derived from the surah number rather than from the text, and carried here so the view does not
    /// have to know the rule. False for Al-Fatiha, where the Basmala is ayah 1 and printing it again
    /// would duplicate it, and false for At-Tawbah, which does not open with it. See `Basmala`.
    var showsBasmala: Bool { Basmala.opensSurah(number) }
}

/// api.quran.com's `/quran/verses/indopak` payload. A separate shape from the Al Quran Cloud DTOs
/// above because it is a different API — verses only, no translation, no audio, no surah metadata.
struct QuranComVersesDTO: Decodable {
    struct Verse: Decodable {
        let textIndopak: String

        enum CodingKeys: String, CodingKey {
            case textIndopak = "text_indopak"
        }
    }

    let verses: [Verse]
}
