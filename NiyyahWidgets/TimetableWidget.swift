import WidgetKit
import SwiftUI

/// The full daily timetable widget (medium / large), with the current period highlighted. Tapping
/// opens Today.
struct TimetableWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TimetableWidget", provider: PrayerProvider()) { entry in
            TimetableWidgetView(entry: entry)
                .widgetURL(URL(string: "niyyah://today"))
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Prayer Timetable")
        .description("All of today's prayer times at a glance.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct TimetableWidgetView: View {
    let entry: PrayerEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.placeName).font(.caption.weight(.semibold)).lineLimit(1)
                Spacer()
                Text("Next: \(entry.next.prayer.widgetName)")
                    .font(.caption2)
                    .foregroundStyle(WidgetPalette.accent)
            }
            .padding(.bottom, 2)

            ForEach(entry.ordered) { item in
                HStack(spacing: 8) {
                    Image(systemName: item.prayer.symbolName)
                        .font(.caption)
                        .foregroundStyle(isNext(item) ? WidgetPalette.accent : .secondary)
                        .frame(width: 18)
                    Text(item.prayer.widgetName)
                        .font(.footnote.weight(isNext(item) ? .semibold : .regular))
                        .foregroundStyle(item.prayer.isSalah ? .primary : .secondary)
                    Spacer()
                    Text(entry.timeString(item.time))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(isNext(item) ? WidgetPalette.accent : .primary)
                        // A fixed trailing column, not just a Spacer. monospacedDigit equalises digit
                        // widths but not string lengths: "4:17 AM" is a character shorter than
                        // "12:28 PM", so flush-right times put their colons in different columns and
                        // the list reads as ragged. Reserving the column aligns them properly.
                        .frame(width: Self.timeColumnWidth, alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    /// Wide enough for the longest 12-hour time ("12:28 PM") at footnote size, so no time truncates.
    private static let timeColumnWidth: CGFloat = 68

    private func isNext(_ item: PrayerItem) -> Bool {
        item.prayer == entry.next.prayer && item.prayer.isSalah
    }
}
