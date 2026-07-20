import Foundation

/// Bridges the pure `NiyyahEngine` to the app's live state. Holds today's timetable as observable
/// state (refreshed on appear / settings change / foreground) and answers `snapshot(at:)` for the
/// hero's per-second countdown.
///
/// `snapshot(at:)` recomputes from scratch each call rather than caching across midnight — the engine
/// is microsecond-cheap, so this trades a negligible amount of work for zero cache-invalidation bugs.
@MainActor
@Observable
final class PrayerTimesProvider {
    private let engine = NiyyahEngine()
    private let settings: SettingsStore

    /// The timetable for the current civil day at the effective location. Drives the timeline list.
    private(set) var todayTimetable: PrayerTimetable

    init(settings: SettingsStore) {
        self.settings = settings
        todayTimetable = NiyyahEngine().today(now: Date(), context: settings.context)
    }

    var location: LocationSnapshot { settings.effectiveLocation }
    var context: SharedPrayerContext { settings.context }

    func refresh(now: Date = Date()) {
        todayTimetable = engine.today(now: now, context: settings.context)
    }

    /// Live current-period / next-prayer / progress around `now`.
    func snapshot(at now: Date) -> TimelineSnapshot {
        engine.snapshot(now: now, context: settings.context)
    }

    func timetable(for date: Date) -> PrayerTimetable {
        engine.timetable(for: date, context: settings.context)
    }
}
