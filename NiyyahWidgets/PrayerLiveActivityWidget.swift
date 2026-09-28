import ActivityKit
import WidgetKit
import SwiftUI

/// Live Activity: a Lock Screen / Dynamic Island presence for the next prayer's countdown. Deliberately
/// restrained and original — Niyyah's own accent colour on the system's default material, no photo
/// backgrounds, no glassmorphism, no arc-and-stock-icon treatment borrowed from any competitor.
struct PrayerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerLiveActivityAttributes.self) { context in
            LockScreenLiveActivityView(state: context.state, isStale: context.isStale)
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
                    if context.isStale {
                        Text("Open Rahmah to refresh")
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(.secondary)
                    } else {
                        Text(context.state.targetTime, style: .timer)
                            .font(.system(.title3, design: .rounded).monospacedDigit())
                            .foregroundStyle(WidgetPalette.accent)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.prayer.symbolName)
                    .foregroundStyle(WidgetPalette.accent)
            } compactTrailing: {
                // Past the target there is nothing truthful to count, so it shows the time itself.
                Text(context.state.targetTime, style: context.isStale ? .time : .timer)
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

/// Note `isStale`. This Live Activity has no push server behind it (see
/// `PrayerLiveActivityController`), so it cannot advance to the next prayer on its own - it changes
/// only when Rahmah is actually opened. The controller sets `staleDate` to the prayer time, and
/// ActivityKit reports `isStale` once that moment has passed.
///
/// Ignoring that flag was actively misleading rather than merely out of date: `Text(_, style: .timer)`
/// past its target does not stop, it reverses and counts upward. So a card reading "NEXT Maghrib,
/// 6:12 PM" sat on the Lock Screen at 9:18 PM showing "3:06:43" - a number that looks exactly like
/// time remaining and was in fact time elapsed. Better to admit the card is out of date than to show
/// a confident countdown to a prayer already prayed.
private struct LockScreenLiveActivityView: View {
    let state: PrayerLiveActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: state.prayer.symbolName)
                .font(.system(size: 26))
                .foregroundStyle(isStale ? Color.secondary : WidgetPalette.accent)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(isStale ? "WAS · \(state.placeName)" : "NEXT · \(state.placeName)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isStale ? Color.secondary : WidgetPalette.accent)
                    .lineLimit(1)
                Text(state.prayer.widgetName)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                if isStale {
                    Text(state.targetTime, style: .time)
                        .font(.system(.title3, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                    Text("Open to refresh")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text(state.targetTime, style: .timer)
                        .font(.system(.title2, design: .rounded).monospacedDigit())
                        .foregroundStyle(WidgetPalette.accent)
                    Text(state.targetTime, style: .time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
    }
}
