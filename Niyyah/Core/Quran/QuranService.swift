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
            let number = arabic.ayahs[i].numberInSurah
            return AyahDisplay(
                id: number,
                // This edition prepends the Basmala to the text of ayah 1 rather than carrying it
                // separately, so without this the first ayah of 112 surahs is not the first ayah.
                // The reader prints it above the list instead, from `SurahDetail.showsBasmala`.
                // `WaqfMarks.joined` last, and the order matters: `Basmala.stripped` removes a
                // prefix and the whitespace after it, which changes where the first word boundary
                // is, and the join works on word boundaries.
                arabic: WaqfMarks.joined(
                    Basmala.stripped(
                        from: Self.cleaned(arabic.ayahs[i].text),
                        surah: arabic.number,
                        ayah: number
                    )
                ),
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
            // Joined for the same reason as the Uthmani path, though it is close to a no-op here:
            // quran.com's IndoPak edition encodes its waqf marks in the Private Use Area and
            // `cleaned` has already removed them (see there for why). Applied anyway, so the two
            // scripts go through the same preparation and neither can quietly diverge from the other
            // if that edition ever starts sending real Unicode marks.
            .map { WaqfMarks.joined(Self.cleaned($0.textIndopak)) }
    }

    /// Strips characters that are not part of the revealed text.
    ///
    /// Two separate pieces of junk, one function, because the rule is the same: a codepoint that is
    /// not Arabic script and not punctuation has no business inside an ayah.
    ///
    /// **The byte-order mark.** Al Quran Cloud serves a stray `U+FEFF` at the start of Al-Fatiha's
    /// first ayah, left in its source data. It is invisible, but it is a formatting control sitting
    /// in front of scripture and it is the first thing the bidirectional algorithm and the shaper
    /// see. Removed by codepoint rather than by trimming the string, because only one surah was
    /// sampled and the same junk could sit anywhere in any ayah.
    ///
    /// **The private-use marks.** quran.com's IndoPak edition encodes its waqf (pause) marks in the
    /// Private Use Area — U+E01A through U+E022 appear 35 times in Al-Kahf alone. Those codepoints
    /// have no standard meaning and render only in quran.com's own font. On iOS the system falls
    /// back to whichever installed font claims them, which is the emoji font, so the surah rendered
    /// with hearts, cars, trams and boats scattered through the text of the Quran.
    ///
    /// They are dropped rather than mapped onto the standard Arabic waqf marks (U+06D6…U+06DC),
    /// because the private convention is quran.com's and is unpublished. A guessed mapping would put
    /// *wrong* pause marks into scripture, and a waqf mark in the wrong place changes where a
    /// reciter stops, which can change the sense of the verse. An omitted recitation aid is a small
    /// loss; an invented one is not a loss but an error.
    ///
    /// **What it deliberately does not do.** No normalisation, no whitespace collapsing, no mark
    /// reordering, and nothing removed from the Arabic block itself. Unicode normalisation is the
    /// tempting one and the most dangerous: it reorders combining marks, and the order of marks on a
    /// letter is part of how the word is read.
    ///
    /// `nonisolated` so it can be reasoned about and tested as the pure string function it is,
    /// rather than through the actor.
    nonisolated static func cleaned(_ text: String) -> String {
        var scalars = text.unicodeScalars
        scalars.removeAll { $0.value == 0xFEFF || (0xE000...0xF8FF).contains($0.value) }
        return String(scalars)
    }
}
