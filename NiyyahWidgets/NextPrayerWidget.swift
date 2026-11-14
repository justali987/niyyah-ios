import WidgetKit
import SwiftUI

/// Next-prayer widget: Home Screen (small/medium) and Lock Screen (rectangular/circular/inline). The
/// countdown ticks by itself via `Text(_, style: .timer)`. Tapping opens Today.
struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPrayerWidget", provider: PrayerProvider()) { entry in
            NextPrayerWidgetView(entry: entry)
                .widgetURL(URL(string: "niyyah://today"))
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Next Prayer")
        .description("The next prayer with a live countdown.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct NextPrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("\(entry.next.prayer.widgetName) \(entry.timeString(entry.next.time))", systemImage: entry.next.prayer.symbolName)
        case .accessoryCircular:
            circular
        case .accessoryRectangular:
            rectangular
        case .systemMedium:
            medium
        default:
            small
        }
    }

    private var circular: some View {
        VStack(spacing: 1) {
            Image(systemName: entry.next.prayer.symbolName).font(.system(size: 14))
            Text(entry.next.time, style: .timer)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .multilineTextAlignment(.center)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(entry.next.prayer.widgetName, systemImage: entry.next.prayer.symbolName)
                .font(.headline)
            Text("in \(Text(entry.next.time, style: .timer))")
                .font(.caption)
            Text("at \(entry.timeString(entry.next.time))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: entry.next.prayer.symbolName)
                Text("Next").font(.caption2).textCase(.uppercase)
            }
            .foregroundStyle(WidgetPalette.accent)
            .font(.caption2.weight(.semibold))

            Text(entry.next.prayer.widgetName)
                .font(.system(.title3, design: .rounded).weight(.semibold))
            Text(entry.next.time, style: .timer)
                .font(.system(.title3, design: .rounded).monospacedDigit())
                .foregroundStyle(WidgetPalette.accent)
            Spacer(minLength: 0)
            Text(entry.timeString(entry.next.time))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var medium: some View {
        switch entry.content {
        case .countdown:
            mediumCountdown
        case .dhikr(let dhikr):
            mediumContent(
                kicker: dhikr.category == .morning ? "MORNING REMEMBRANCE" : "EVENING REMEMBRANCE",
                arabic: dhikr.arabic,
                translation: Text(dhikr.translation),
                citation: Text(dhikr.citation)
            )
        case .hadith(let hadith):
            mediumContent(
                kicker: "AS PRAYER NEARS",
                arabic: hadith.arabic,
                translation: Text(hadith.translation),
                citation: Text(hadith.citation)
            )
        }
    }

    private var mediumCountdown: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("NEXT · \(entry.placeName)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(WidgetPalette.accent)
                    .lineLimit(1)
                Text(entry.next.prayer.widgetName)
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                Text(entry.next.time, style: .timer)
                    .font(.system(.title3, design: .rounded).monospacedDigit())
                    .foregroundStyle(WidgetPalette.accent)
                Text("at \(entry.timeString(entry.next.time))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 5) {
                ForEach(upcoming) { item in
                    HStack {
                        Text(item.prayer.widgetName).font(.caption)
                        Spacer()
                        Text(entry.timeString(item.time))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            // Fixed column so times align — see TimetableWidget for why a Spacer
                            // alone leaves them ragged.
                            .frame(width: 58, alignment: .trailing)
                    }
                }
            }
            .frame(width: 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// The companion content — adhkar or a situational hadith — replacing the countdown for a window
    /// around it (see `WidgetContent.current`). Kept to plain text (no design-system dependency, which
    /// lives in the app target) so it renders identically in every widget mode.
    private func mediumContent(kicker: String, arabic: String, translation: Text, citation: Text) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(kicker)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(WidgetPalette.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(arabic)
                // Same reason as DhikrCard: this is the adhkar text, vocalised and partly Quran.
                // The widget is a separate binary, so the font has to be registered in its own
                // Info.plist and the file copied into its own bundle -- both in project.yml.
                .font(.custom(ArabicFonts.uthmani, fixedSize: 16))
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineLimit(2)
            translation
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)
            citation
                .font(.caption2.italic())
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// The three salah after "now" for the medium widget's side column.
    private var upcoming: [PrayerItem] {
        let future = entry.ordered.filter { $0.prayer.isSalah && $0.time >= entry.date }
        let base = future.isEmpty ? entry.ordered.filter { $0.prayer.isSalah } : future
        return Array(base.prefix(3))
    }
}
