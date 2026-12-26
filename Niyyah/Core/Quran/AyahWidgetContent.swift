import Foundation
import WidgetKit

/// Keeps the Lock Screen widget's ayahs stocked.
///
/// **Why the app fetches and the widget never does.** A widget extension is given a few seconds and
/// a small memory budget, is woken on the system's schedule rather than its own, and may be built
/// while the phone has no network at all. Anything it needs has to be sitting in the App Group
/// before it runs. So the app fills `AyahCache` while it is open and the widget only ever reads.
///
/// **Why a few at a time rather than all at once.** `api.alquran.cloud` is free and key-less, and
/// the selection is about a hundred ayahs. Firing a hundred requests the first time someone opens
/// Rahmah would be a burst against a service that is doing this for nothing, to fill a widget that
/// consumes one ayah an hour. Topping up a handful per foreground stays ahead of what is read —
/// eight ayahs is eight hours of rotation — and the cache is complete within a fortnight of
/// ordinary use. Until then the widget rotates whatever it already has.
///
/// The translation is Saheeh International, fetched rather than bundled, which is the same posture
/// the reader has had since it shipped. `AyahCache` explains why that distinction is kept.
@MainActor
final class AyahWidgetContent {

    /// Must match the `kind` string the widget registers, or reloads silently go nowhere.
    /// `nonisolated` because a `static` on a `@MainActor` type is main-actor isolated by default,
    /// and this is read from `WidgetCenter.reloadTimelines(ofKind:)` callers and from tests that
    /// are not on the main actor. An immutable `String` has nothing to protect.
    nonisolated static let widgetKind = "AyahWidget"

    private let cache: AyahCache
    private let baseURL = URL(string: "https://api.alquran.cloud/v1")!
    private let session: URLSession

    init(cache: AyahCache = AyahCache(), session: URLSession = .shared) {
        self.cache = cache
        self.session = session
    }

    /// Fetches up to `limit` ayahs that are not cached yet, then reloads the widget if anything
    /// arrived.
    ///
    /// Returns how many were added, which is what the tests assert on. Failures are counted, not
    /// thrown: a reference the service rejects — a curation mistake, or an edition that does not
    /// carry it — must not stop the ayahs behind it in the queue from ever being fetched.
    @discardableResult
    func topUp(limit: Int = 8) async -> Int {
        let wanted = cache.missing().prefix(max(0, limit))
        guard !wanted.isEmpty else { return 0 }

        var fetched: [CachedAyah] = []
        for reference in wanted {
            guard let ayah = await fetch(reference) else { continue }
            fetched.append(ayah)
        }

        guard !fetched.isEmpty else { return 0 }
        cache.merge(fetched)
        WidgetCenter.shared.reloadTimelines(ofKind: Self.widgetKind)
        return fetched.count
    }

    /// One ayah in two editions: the Uthmani Arabic and the Saheeh International English.
    ///
    /// Both come back in a single response, so the words and the surah name printed beside them are
    /// always from the same request — the property `CachedAyah` exists to preserve.
    private func fetch(_ reference: AyahReference) async -> CachedAyah? {
        let path = "ayah/\(reference.surah):\(reference.ayah)/editions/quran-uthmani,en.sahih"
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else { return nil }
        guard
            let (data, response) = try? await session.data(from: url),
            (response as? HTTPURLResponse)?.statusCode == 200,
            let decoded = try? JSONDecoder().decode(
                QuranAPIResponse<[AyahEditionDTO]>.self, from: data
            ),
            decoded.data.count == 2
        else { return nil }

        let arabic = decoded.data[0]
        let translation = decoded.data[1]
        // The reference asked for is the reference that must be stored. If the service answered
        // with a different ayah the entry is dropped rather than filed under the wrong citation.
        guard
            arabic.surah.number == reference.surah,
            arabic.numberInSurah == reference.ayah,
            translation.surah.number == reference.surah,
            translation.numberInSurah == reference.ayah
        else { return nil }

        // Al-Ikhlas 1 and every other ayah 1 come back with the Basmala prepended, while the
        // English edition beside them does not carry it. Left in, the Lock Screen would show two
        // lines of Arabic against a translation of one of them.
        // Joined here too, not only in the reader. The widget sets the same vocalised Arabic in the
        // same Amiri Quran, so a mark with no base letter sits on the baseline there as well — on the
        // Lock Screen, which is the one surface a person sees without opening anything.
        let text = WaqfMarks.joined(
            Basmala.stripped(
                from: QuranService.cleaned(arabic.text),
                surah: reference.surah,
                ayah: reference.ayah
            )
        )
        guard !text.isEmpty, !translation.text.isEmpty else { return nil }

        return CachedAyah(
            surah: reference.surah,
            ayah: reference.ayah,
            surahEnglishName: arabic.surah.englishName,
            arabic: text,
            translation: translation.text
        )
    }
}

/// One ayah as `/v1/ayah/{surah}:{ayah}/editions/…` returns it — the same envelope the reader
/// decodes, but with the surah nested inside the ayah rather than the other way round.
struct AyahEditionDTO: Decodable {
    struct SurahDTO: Decodable {
        let number: Int
        let englishName: String
    }

    let numberInSurah: Int
    let text: String
    let surah: SurahDTO
}
