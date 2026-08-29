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
///
/// The IndoPak script comes from a second source (api.quran.com), because Al Quran Cloud publishes
/// only Uthmani-family Arabic editions. See `surahDetail(number:script:)` for how the two are joined
/// and what happens when the second source is unavailable.
actor QuranService {
    static let shared = QuranService()

    private let baseURL = URL(string: "https://api.alquran.cloud/v1")!
    private let quranComURL = URL(string: "https://api.quran.com/api/v4")!
    private var surahListCache: [SurahSummary]?
    private var surahDetailCache: [CacheKey: SurahDetail] = [:]

    private struct CacheKey: Hashable {
        let number: Int
        let script: QuranScript
    }

    func surahList() async throws -> [SurahSummary] {
        if let surahListCache { return surahListCache }
        let url = baseURL.appendingPathComponent("surah")
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(QuranAPIResponse<[SurahSummary]>.self, from: data)
        surahListCache = decoded.data
        return decoded.data
    }

    /// A surah in the requested script, with translation and recitation attached.
    ///
    /// Uthmani is one request. IndoPak is two, and the Uthmani request still happens first — the
    /// translation, the audio URLs and the surah's names all come from Al Quran Cloud regardless of
    /// script, so the second call only supplies replacement Arabic lines. That ordering is also the
    /// safety net: if api.quran.com is down, slow, or returns a different number of ayahs, the reader
    /// falls back to a complete Uthmani surah instead of failing. A wrong script is a preference not
    /// honoured; an error screen is a Quran the user cannot read.
    func surahDetail(number: Int, script: QuranScript) async throws -> SurahDetail {
        if let cached = surahDetailCache[CacheKey(number: number, script: script)] { return cached }

        let base = try await fetchBase(number: number)
        surahDetailCache[CacheKey(number: number, script: .uthmani)] = base

        guard script == .indopak else { return base }

        guard let lines = try? await fetchIndoPakLines(number: number),
              lines.count == base.ayahs.count
        else {
            // Deliberately not cached under the IndoPak key. This is a degraded result, and the next
            // time the surah is opened it should try the real thing again rather than serving
            // Uthmani for the rest of the session because of one flaky request.
            return base
        }

        let merged = SurahDetail(
            number: base.number,
            arabicName: base.arabicName,
            englishName: base.englishName,
            englishNameTranslation: base.englishNameTranslation,
            ayahs: zip(base.ayahs, lines).map { ayah, arabic in
                AyahDisplay(
                    id: ayah.id,
                    arabic: arabic,
                    translation: ayah.translation,
                    audioURL: ayah.audioURL
                )
            },
            scriptShown: .indopak
        )
        surahDetailCache[CacheKey(number: number, script: .indopak)] = merged
        return merged
    }

    /// One request, three editions at once: `quran-uthmani` (Arabic), `en.sahih` (Saheeh
    /// International translation), `ar.alafasy` (Mishary Alafasy recitation, for the audio URLs).
    private func fetchBase(number: Int) async throws -> SurahDetail {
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

        return SurahDetail(
            number: arabic.number,
            arabicName: arabic.name,
            englishName: arabic.englishName,
            englishNameTranslation: arabic.englishNameTranslation,
            ayahs: ayahs,
            scriptShown: .uthmani
        )
    }

    /// The surah's ayahs in IndoPak orthography, in order. Text only — this endpoint carries no
    /// translation or audio, which is why it is merged onto the Al Quran Cloud result rather than
    /// replacing it.
    private func fetchIndoPakLines(number: Int) async throws -> [String] {
        var components = URLComponents(
            url: quranComURL.appendingPathComponent("quran/verses/indopak"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [URLQueryItem(name: "chapter_number", value: String(number))]
        guard let url = components.url else { throw QuranServiceError.invalidResponse }

        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(QuranComVersesDTO.self, from: data)
            .verses
            .map { Self.strippingPrivateUseMarks($0.textIndopak) }
    }

    /// Removes Unicode Private Use Area characters from Quranic text.
    ///
    /// quran.com's IndoPak edition encodes its waqf (pause) marks in the PUA — U+E01A through
    /// U+E022 appear 35 times in Al-Kahf alone. Those codepoints have no standard meaning; they
    /// render only in quran.com's own bundled font. On iOS the system falls back to whichever
    /// installed font claims them, which is the emoji font — so the surah rendered with hearts,
    /// cars, trams and boats scattered through the text of the Quran.
    ///
    /// They are dropped rather than translated to the standard Arabic waqf marks (U+06D6…U+06DC),
    /// because the PUA-to-meaning mapping is quran.com's private convention and is not published.
    /// A guessed mapping would put *wrong* pause marks into scripture, and a waqf mark in the wrong
    /// place changes where a reciter stops, which can change the sense of the verse. An omitted
    /// recitation aid is a small loss; an invented one is not a loss but an error.
    private static func strippingPrivateUseMarks(_ text: String) -> String {
        var scalars = text.unicodeScalars
        scalars.removeAll { (0xE000...0xF8FF).contains($0.value) }
        return String(scalars)
    }
}
