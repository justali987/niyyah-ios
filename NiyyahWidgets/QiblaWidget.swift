import WidgetKit
import SwiftUI

/// A Qibla shortcut widget. It can't run the live compass in a widget, so it shows the Qibla bearing
/// (from the last known location) as a static arrow and deep-links into the app's live Qibla screen.
struct QiblaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QiblaWidget", provider: PrayerProvider()) { entry in
            QiblaWidgetView(entry: entry)
                .widgetURL(URL(string: "niyyah://qibla"))
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Qibla")
        .description("The Qibla direction, and a tap into the live compass.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct QiblaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                Image(systemName: "location.north.fill")
                    .font(.title3)
                    .rotationEffect(.degrees(entry.qiblaBearing))
                VStack {
                    Spacer()
                    Text("\(Int(entry.qiblaBearing.rounded()))°").font(.system(size: 10, weight: .semibold))
                }
            }
        default:
            VStack(spacing: 6) {
                Text("QIBLA").font(.caption2.weight(.semibold)).foregroundStyle(WidgetPalette.emerald)
                Image(systemName: "location.north.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(WidgetPalette.emerald)
                    .rotationEffect(.degrees(entry.qiblaBearing))
                Text("\(Int(entry.qiblaBearing.rounded()))° from north")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("Tap for the live compass")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
