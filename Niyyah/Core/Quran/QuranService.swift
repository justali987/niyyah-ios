import Foundation

enum QuranServiceError: Error {
    case invalidResponse
}

/// Reads Quran text, an English translation, and per-ayah recitation audio from the free, key-less
/// Al Quran Cloud API (api.alquran.cloud) — text/translation licensing and commercial-use terms at
/// alquran.cloud/terms-and-conditions. Unlike the rest of Niyyah, this genuinely needs the network —
/// bundling the full Quran text/audio on-device was the alternative, traded off deliberately for a
/// much smaller app size. Results are cached in memory for the session so re-opening a surah you've
/// already read doesn't refetch it.
actor QuranService {
    static let shared = QuranService()

    private let baseURL = URL(string: "https://api.alquran.cloud/v1")!
    private var surahListCache: [SurahSummary]?
    private var surahDetailCache: [Int: SurahDetail] = [:]

    func surahList() async throws -> [SurahSummary] {
        if let surahListCache { return surahListCache }
        let url = baseURL.appendingPathComponent("surah")
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(QuranAPIResponse<[SurahSummary]>.self, from: data)
        surahListCache = decoded.data
        return decoded.data
    }

    /// One request, three editions at once: `quran-uthmani` (Arabic), `en.sahih` (Saheeh
    /// International translation), `ar.alafasy` (Mishary Alafasy recitation, for the audio URLs).
    func surahDetail(number: Int) async throws -> SurahDetail {
        if let cached = surahDetailCache[number] { return cached }

        let url = baseURL.appendingPathComponent("surah/\(number)/editions/quran-uthmani,en.sahih,ar.alafasy")
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(QuranAPIResponse<[SurahEditionDTO]>.self, from: data)
        guard decoded.data.count == 3 else { throw QuranServiceError.invalidResponse }

        let arabic = decoded.data[0]
        let translation = decoded.data[1]
        let audio = decoded.data[2]
        guard arabic.ayahs.count == translation.ayahs.count, arabic.ayahs.count == audio.ayahs.count else {
            throw QuranServiceError.invalidResponse
        }

        let ayahs = (0..<arabic.ayahs.count).map { i -> AyahDisplay in
            AyahDisplay(
                id: arabic.ayahs[i].numberInSurah,
                arabic: arabic.ayahs[i].text,
                translation: translation.ayahs[i].text,
                audioURL: audio.ayahs[i].audio.flatMap(URL.init(string:))
            )
        }

        let detail = SurahDetail(
            number: arabic.number,
            arabicName: arabic.name,
            englishName: arabic.englishName,
            englishNameTranslation: arabic.englishNameTranslation,
            ayahs: ayahs
        )
        surahDetailCache[number] = detail
        return detail
    }
}
