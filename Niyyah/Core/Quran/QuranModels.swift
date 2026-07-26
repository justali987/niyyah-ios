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
/// fetched together. See `QuranService.surahDetail(number:)`.
struct SurahDetail: Sendable {
    let number: Int
    let arabicName: String
    let englishName: String
    let englishNameTranslation: String
    let ayahs: [AyahDisplay]
}
