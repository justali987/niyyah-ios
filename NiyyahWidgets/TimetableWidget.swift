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
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func isNext(_ item: PrayerItem) -> Bool {
        item.prayer == entry.next.prayer && item.prayer.isSalah
    }
}
