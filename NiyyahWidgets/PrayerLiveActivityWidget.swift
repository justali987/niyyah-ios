import ActivityKit
import WidgetKit
import SwiftUI

/// Live Activity: a Lock Screen / Dynamic Island presence for the next prayer's countdown. Deliberately
/// restrained and original — Niyyah's own accent colour on the system's default material, no photo
/// backgrounds, no glassmorphism, no arc-and-stock-icon treatment borrowed from any competitor.
struct PrayerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerLiveActivityAttributes.self) { context in
            LockScreenLiveActivityView(state: context.state)
                .activitySystemActionForegroundColor(WidgetPalette.accent)
                .widgetURL(URL(string: "niyyah://today"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.prayer.symbolName)
                        .font(.title2)
                        .foregroundStyle(WidgetPalette.accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.targetTime, style: .time)
                        .font(.system(.body, design: .rounded).weight(.semibold).monospacedDigit())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.prayer.widgetName)
                        .font(.system(.headline, design: .rounded))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.targetTime, style: .timer)
                        .font(.system(.title3, design: .rounded).monospacedDigit())
                        .foregroundStyle(WidgetPalette.accent)
                }
            } compactLeading: {
                Image(systemName: context.state.prayer.symbolName)
                    .foregroundStyle(WidgetPalette.accent)
            } compactTrailing: {
                Text(context.state.targetTime, style: .timer)
                    .font(.caption.monospacedDigit())
                    .frame(width: 44)
            } minimal: {
                Image(systemName: context.state.prayer.symbolName)
                    .foregroundStyle(WidgetPalette.accent)
            }
            .widgetURL(URL(string: "niyyah://today"))
        }
    }
}

private struct LockScreenLiveActivityView: View {
    let state: PrayerLiveActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: state.prayer.symbolName)
                .font(.system(size: 26))
                .foregroundStyle(WidgetPalette.accent)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text("NEXT · \(state.placeName)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(WidgetPalette.accent)
                    .lineLimit(1)
                Text(state.prayer.widgetName)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(state.targetTime, style: .timer)
                    .font(.system(.title2, design: .rounded).monospacedDigit())
                    .foregroundStyle(WidgetPalette.accent)
                Text(state.targetTime, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }
}
