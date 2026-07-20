import Foundation

/// A single marker (prayer or sunrise) at a concrete instant, tagged with which civil day it belongs
/// to relative to "today" (−1 yesterday, 0 today, +1 tomorrow). The `dayOffset` lets the timeline
/// reason across midnight without ambiguity (e.g. "next" being tomorrow's Fajr just after Isha).
public struct PrayerMoment: Equatable, Sendable, Identifiable {
    public let prayer: Prayer
    public let time: Date
    public let dayOffset: Int

    public init(prayer: Prayer, time: Date, dayOffset: Int) {
        self.prayer = prayer
        self.time = time
        self.dayOffset = dayOffset
    }

    public var id: String { "\(dayOffset):\(prayer.rawValue)" }
}

/// The six computed markers for one civil day at one location. Stored keyed by `Prayer`; ordered
/// access relies on `Prayer.allCases` already being chronological and the times being monotonic.
public struct PrayerTimetable: Equatable, Sendable {
    /// Local midnight of the civil day these markers belong to.
    public let day: Date
    public let coordinates: Coordinates
    public let timeZoneIdentifier: String
    private let storage: [Prayer: Date]

    public init(day: Date, coordinates: Coordinates, timeZone: TimeZone, times: [Prayer: Date]) {
        self.day = day
        self.coordinates = coordinates
        self.timeZoneIdentifier = timeZone.identifier
        self.storage = times
    }

    public func time(for prayer: Prayer) -> Date {
        storage[prayer] ?? day
    }

    public var fajr: Date { time(for: .fajr) }
    public var sunrise: Date { time(for: .sunrise) }
    public var dhuhr: Date { time(for: .dhuhr) }
    public var asr: Date { time(for: .asr) }
    public var maghrib: Date { time(for: .maghrib) }
    public var isha: Date { time(for: .isha) }

    /// All six markers in chronological order.
    public var ordered: [(prayer: Prayer, time: Date)] {
        Prayer.allCases.map { ($0, time(for: $0)) }
    }

    /// The five obligatory prayers only (drops sunrise), chronological.
    public var salahOnly: [(prayer: Prayer, time: Date)] {
        ordered.filter { $0.prayer.isSalah }
    }

    public func moments(dayOffset: Int) -> [PrayerMoment] {
        ordered.map { PrayerMoment(prayer: $0.prayer, time: $0.time, dayOffset: dayOffset) }
    }
}

/// A resolved view of "where we are in the day": which period we're inside, what's next, and how far
/// along we are between the two (for the hero's progress arc). Pure value type so both the app and
/// the widget derive it identically.
public struct TimelineSnapshot: Equatable, Sendable {
    public let now: Date
    /// The most recent marker that has already begun — the period the user is currently in. Nil only
    /// in the pathological case where no earlier marker was supplied.
    public let current: PrayerMoment?
    /// The next upcoming marker. Always present (tomorrow's markers guarantee it).
    public let next: PrayerMoment
    /// Start instant of the current period (== `current?.time`), used as the progress anchor.
    public let currentStart: Date
    /// 0…1 progress from `currentStart` to `next.time`.
    public let progress: Double

    public var timeUntilNext: TimeInterval { next.time.timeIntervalSince(now) }
}

/// Timeline reasoning over three consecutive days. Kept in NiyyahKit (not the app) so the widget and
/// unit tests compute the exact same "next prayer" the Today screen shows.
public enum PrayerTimeline {

    /// Builds a snapshot from yesterday/today/tomorrow timetables and the current instant. Yesterday
    /// is required so that "current period" is correct in the window between midnight and Fajr (where
    /// the active period is yesterday's Isha).
    public static func snapshot(
        now: Date,
        yesterday: PrayerTimetable,
        today: PrayerTimetable,
        tomorrow: PrayerTimetable
    ) -> TimelineSnapshot {
        let moments = (yesterday.moments(dayOffset: -1)
            + today.moments(dayOffset: 0)
            + tomorrow.moments(dayOffset: 1))
            .sorted { $0.time < $1.time }

        // `next` is the first marker strictly after now. With tomorrow included this is always found;
        // the fallback (last moment) only guards against an empty array, which never occurs here.
        let next = moments.first { $0.time > now } ?? moments[moments.count - 1]
        let current = moments.last { $0.time <= now }
        let currentStart = current?.time ?? next.time.addingTimeInterval(-3600)

        let total = next.time.timeIntervalSince(currentStart)
        let elapsed = now.timeIntervalSince(currentStart)
        let progress = total > 0 ? min(max(elapsed / total, 0), 1) : 0

        return TimelineSnapshot(
            now: now,
            current: current,
            next: next,
            currentStart: currentStart,
            progress: progress
        )
    }
}
