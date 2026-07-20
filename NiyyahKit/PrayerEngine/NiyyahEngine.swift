import Foundation

/// A thin facade that turns a `SharedPrayerContext` (location + preferences) plus "now" into the
/// derived values every surface needs: a day's timetable, the live timeline snapshot, and the next
/// prayer. Having one place for the yesterday/today/tomorrow plumbing means the app, the widget and
/// the App Intents can never drift apart on what "next prayer" is.
public struct NiyyahEngine: Sendable {
    public let calculator: PrayerTimeCalculating

    public init(calculator: PrayerTimeCalculating = AstronomicalPrayerCalculator()) {
        self.calculator = calculator
    }

    private func calendar(for context: SharedPrayerContext) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = context.location.timeZone
        return calendar
    }

    /// The timetable for the civil day containing `date`, at the context's effective location.
    public func timetable(for date: Date, context: SharedPrayerContext) -> PrayerTimetable {
        calculator.timetable(
            for: date,
            coordinates: context.location.coordinates,
            configuration: context.preferences.configuration,
            timeZone: context.location.timeZone
        )
    }

    /// Today's timetable in the location's time zone.
    public func today(now: Date, context: SharedPrayerContext) -> PrayerTimetable {
        timetable(for: now, context: context)
    }

    /// The live snapshot (current period, next prayer, progress) around `now`.
    public func snapshot(now: Date, context: SharedPrayerContext) -> TimelineSnapshot {
        let cal = calendar(for: context)
        let yesterday = timetable(for: cal.date(byAdding: .day, value: -1, to: now) ?? now, context: context)
        let today = timetable(for: now, context: context)
        let tomorrow = timetable(for: cal.date(byAdding: .day, value: 1, to: now) ?? now, context: context)
        return PrayerTimeline.snapshot(now: now, yesterday: yesterday, today: today, tomorrow: tomorrow)
    }

    /// Just the next upcoming prayer (used by the widget and the "Show next prayer" intent).
    public func nextPrayer(now: Date, context: SharedPrayerContext) -> PrayerMoment {
        snapshot(now: now, context: context).next
    }
}
