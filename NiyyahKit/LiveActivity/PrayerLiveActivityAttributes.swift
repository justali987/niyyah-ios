import Foundation
import ActivityKit

/// The schema for Niyyah's Live Activity: a Lock Screen / Dynamic Island presence for "next prayer".
/// Declared in NiyyahKit (not the app or the widget extension alone) because ActivityKit requires the
/// process that starts the Activity and the process that renders it to share the exact same type —
/// NiyyahKit is compiled into both.
public struct PrayerLiveActivityAttributes: ActivityAttributes {
    /// Everything the Activity needs to render, refreshed whenever the app has fresh state (launch,
    /// foreground, or a settings change). There is no push server behind this — like the rest of
    /// Niyyah, it is entirely on-device — so between refreshes the countdown ticks on its own via
    /// `Text(_, style: .timer)` in the widget, exactly like the existing Home/Lock Screen widgets.
    public struct ContentState: Codable, Hashable, Sendable {
        public var prayer: Prayer
        public var targetTime: Date
        public var periodStart: Date
        public var placeName: String

        public init(prayer: Prayer, targetTime: Date, periodStart: Date, placeName: String) {
            self.prayer = prayer
            self.targetTime = targetTime
            self.periodStart = periodStart
            self.placeName = placeName
        }
    }

    public init() {}
}

extension PrayerLiveActivityAttributes.ContentState {
    /// Pure mapping from the engine's timeline snapshot to the Activity's content — kept separate from
    /// any ActivityKit call so it's directly unit-testable without touching the Activity runtime.
    public static func from(snapshot: TimelineSnapshot, placeName: String) -> Self {
        Self(
            prayer: snapshot.next.prayer,
            targetTime: snapshot.next.time,
            periodStart: snapshot.currentStart,
            placeName: placeName
        )
    }
}
