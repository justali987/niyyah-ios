import Foundation

/// One ayah with the text that was fetched for it.
///
/// The surah's name is stored alongside the words rather than being looked up later, because the
/// citation and the text must have come from the same response. If they were assembled from two
/// places, a stale or partial cache could print one ayah under another's reference — and a
/// misattributed verse of the Quran is not a cosmetic bug.
public struct CachedAyah: Codable, Sendable, Hashable, Identifiable {
    public let surah: Int
    public let ayah: Int
    /// As the source gave it — "Al-A'raf", not "Surah Al-A'raf".
    public let surahEnglishName: String
    public let arabic: String
    /// Saheeh International, as fetched. Never app-authored and never machine-translated; see
    /// `Dhikr` for why religious text is a plain `String` and stays out of the string catalogue.
    public let translation: String

    public var id: String { "\(surah):\(ayah)" }
    public var reference: AyahReference { AyahReference(surah, ayah) }

    /// "Surah Al-A'raf, 7:56" — the shape the Lock Screen prints.
    public var citation: String { "Surah \(surahEnglishName), \(surah):\(ayah)" }

    public init(surah: Int, ayah: Int, surahEnglishName: String, arabic: String, translation: String) {
        self.surah = surah
        self.ayah = ayah
        self.surahEnglishName = surahEnglishName
        self.arabic = arabic
        self.translation = translation
    }
}

/// The ayahs the widget can show, in the App Group container both processes can reach.
///
/// **Why a cache and not a bundled file.** The Arabic is public domain; the English is Saheeh
/// International, which Rahmah does not own. The reader already streams it from
/// `api.alquran.cloud` under that service's terms, so caching the same text for the widget keeps
/// the app in exactly the rights posture it already has, rather than adding redistribution of a
/// copyrighted translation inside the binary. See `docs/ATHAN-AUDIO-AUDIT.md` for why that
/// distinction is taken seriously here.
///
/// **Why `UserDefaults` and not a file.** It is what `SharedStore` already uses for the App Group,
/// so there is one mechanism to understand and one place for the simulator's unsigned-build
/// fallback to live. The payload is on the order of tens of kilobytes, which is well inside what
/// this is suited to — if the selection ever grew into the thousands this should become a file.
public struct AyahCache: @unchecked Sendable {
    private static let key = "niyyah.ayahCache.v1"

    private let defaults: UserDefaults

    /// Inject a specific `UserDefaults` in tests; defaults to the App Group suite (or `.standard`
    /// if the group is unavailable, as on an unsigned simulator build).
    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: AppGroup.identifier) ?? .standard
    }

    public func read() -> [CachedAyah] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return (try? JSONDecoder().decode([CachedAyah].self, from: data)) ?? []
    }

    public func write(_ ayahs: [CachedAyah]) {
        guard let data = try? JSONEncoder().encode(ayahs) else { return }
        defaults.set(data, forKey: Self.key)
    }

    /// Adds newly fetched ayahs, replacing any already held for the same reference.
    ///
    /// Merging rather than appending is what makes the top-up loop safe to run repeatedly: the
    /// refresher fetches a handful at a time across launches, and a reference that arrives twice —
    /// because a write raced or a fetch was retried — must not become two entries, or the rotation
    /// would show it twice as often as the rest.
    ///
    /// Order follows `AyahSelection.unique` so the stored array is stable between runs and does not
    /// depend on the order things happened to be fetched in.
    public func merge(_ incoming: [CachedAyah]) {
        var byReference = Dictionary(
            read().map { ($0.reference, $0) },
            uniquingKeysWith: { _, newer in newer }
        )
        for ayah in incoming { byReference[ayah.reference] = ayah }
        write(AyahSelection.unique.compactMap { byReference[$0] })
    }

    /// Which curated references are not held yet, in the selection's own order.
    public func missing() -> [AyahReference] {
        let held = Set(read().map(\.reference))
        return AyahSelection.unique.filter { !held.contains($0) }
    }

    public func removeAll() {
        defaults.removeObject(forKey: Self.key)
    }
}
