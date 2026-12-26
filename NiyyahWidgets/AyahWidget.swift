import SwiftUI
import WidgetKit

/// An ayah on the Lock Screen, changing on the hour.
///
/// **Where the content comes from.** Nowhere in this process. The widget reads `AyahCache` out of
/// the App Group and never touches the network: an extension is woken on the system's schedule,
/// given a few seconds and a small memory budget, and may well be built with no connection at all.
/// `AyahWidgetContent` in the app fills the cache while Rahmah is open.
///
/// **Why the Arabic is Amiri Quran and only ever Uthmani.** `project.yml` registers `AmiriQuran.ttf`
/// for this extension and deliberately excludes the IndoPak face to keep the bundle small. That is
/// not a limitation here: the IndoPak script is the one needing an OpenType feature switched on to
/// place a kasra under a shadda (`QuranFont`), and `QuranFont` lives in the app target. Uthmani
/// needs no such setting, so the widget renders the script that is correct by default rather than
/// the one that would silently be wrong.
struct AyahWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AyahWidget", provider: AyahProvider()) { entry in
            AyahWidgetView(entry: entry)
                .widgetURL(URL(string: "niyyah://quran"))
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Ayah")
        .description("A short ayah, changing every hour.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall, .systemMedium])
    }
}

struct AyahEntry: TimelineEntry {
    let date: Date
    /// `nil` only before the app has managed a single fetch.
    let ayah: CachedAyah?
}

struct AyahProvider: TimelineProvider {
    private let cache = AyahCache()

    func placeholder(in context: Context) -> AyahEntry {
        AyahEntry(date: Date(), ayah: AyahProvider.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (AyahEntry) -> Void) {
        let now = Date()
        let cached = cache.read()
        // The gallery preview must show something, so an empty cache falls back to the sample
        // rather than to the "open Rahmah" prompt — nobody picks a widget that looks broken.
        completion(AyahEntry(date: now, ayah: AyahRotation.ayah(at: now, from: cached) ?? (context.isPreview ? AyahProvider.sample : nil)))
    }

    /// A day of hourly entries.
    ///
    /// WidgetKit decides for itself when to ask again, and it is stingy. A timeline ending at "now"
    /// would leave yesterday's ayah on the Lock Screen whenever the system declined to refresh, so
    /// the rotation is precomputed a day ahead — it is pure arithmetic over a cache already in
    /// memory, and `AyahRotation` gives the same answer in both processes.
    ///
    /// `.after` rather than `.atEnd` so a day with no app launch still asks for more.
    func getTimeline(in context: Context, completion: @escaping (Timeline<AyahEntry>) -> Void) {
        let now = Date()
        let cached = cache.read()
        let marks = AyahRotation.hourMarks(from: now, count: 24)
        let entries = marks.map { mark in
            AyahEntry(date: mark, ayah: AyahRotation.ayah(at: mark, from: cached))
        }
        completion(Timeline(entries: entries, policy: .after(AyahRotation.nextChange(after: marks.last ?? now))))
    }

    /// Shown in the widget gallery and while a real entry is loading. Al-Fatiha 1:6, which is the
    /// one ayah every reader already knows by heart, so a placeholder cannot be mistaken for a
    /// claim about what the widget will show.
    static let sample = CachedAyah(
        surah: 1,
        ayah: 6,
        surahEnglishName: "Al-Fatihah",
        arabic: "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ",
        translation: "Guide us to the straight path."
    )
}

struct AyahWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AyahEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            inline
        case .systemSmall:
            small
        case .systemMedium:
            medium
        default:
            rectangular
        }
    }

    // MARK: - Lock Screen

    /// The shape the Lock Screen gets: the reference, then the meaning.
    ///
    /// No Arabic here on purpose. Accessory widgets are rendered monochrome into roughly 160×72
    /// points, and vocalised Quranic Arabic at that size with the marks flattened to one colour is
    /// harder to read than not showing it — the reader is a tap away for anyone who wants it.
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let ayah = entry.ayah {
                Label(ayah.citation, systemImage: "book")
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                Text(ayah.translation)
                    .font(.caption2)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                placeholderLines
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One line beside the clock, so the reference rather than the meaning: an ayah truncated to
    /// about twenty characters stops mid-clause, and half a sentence of scripture is worse than
    /// none of it.
    private var inline: some View {
        Label(entry.ayah?.citation ?? "Ayah", systemImage: "book")
    }

    // MARK: - Home Screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let ayah = entry.ayah {
                Text(ayah.arabic)
                    .font(.custom(ArabicFonts.uthmani, fixedSize: 17))
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.trailing)
                    // No `.environment(\.layoutDirection, .rightToLeft)` here. It would place this
                    // frame *inside* that environment, where `.trailing` resolves to the left edge
                    // and the Arabic would sit against the wrong margin — the same inversion that
                    // caught the surah list. Bidi within the text is Core Text’s job and happens
                    // regardless; layoutDirection only decides which way the container leans.
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Spacer(minLength: 0)
                Text(ayah.citation)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                placeholderLines
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let ayah = entry.ayah {
                Text(ayah.arabic)
                    .font(.custom(ArabicFonts.uthmani, fixedSize: 18))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.trailing)
                    // No `.environment(\.layoutDirection, .rightToLeft)` here. It would place this
                    // frame *inside* that environment, where `.trailing` resolves to the left edge
                    // and the Arabic would sit against the wrong margin — the same inversion that
                    // caught the surah list. Bidi within the text is Core Text’s job and happens
                    // regardless; layoutDirection only decides which way the container leans.
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text(ayah.translation)
                    .font(.caption)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text(ayah.citation)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                placeholderLines
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// Only ever seen before the app has fetched anything at all. It names the fix rather than
    /// leaving a blank rectangle that reads as a broken widget.
    private var placeholderLines: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Ayah", systemImage: "book")
                .font(.caption2.weight(.semibold))
            Text("Open Rahmah once to load ayahs.")
                .font(.caption2)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }
}
