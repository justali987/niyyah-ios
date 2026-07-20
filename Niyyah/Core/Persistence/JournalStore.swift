import Foundation
import SwiftData

/// A thin, testable wrapper over the SwiftData `ModelContext` for prayer logs and reflections. Views
/// call these intent-style methods instead of touching the context directly, so the "one log per
/// (day, prayer)" rule and day-key bookkeeping live in exactly one place.
@MainActor
final class JournalStore {
    private let context: ModelContext
    private let timeZone: TimeZone

    init(context: ModelContext, timeZone: TimeZone = .current) {
        self.context = context
        self.timeZone = timeZone
    }

    // MARK: - Prayer logs

    /// Records (or updates) that a prayer was performed. Idempotent per (day, prayer).
    @discardableResult
    func log(
        _ prayer: Prayer,
        prayerDate: Date,
        status: PrayerStatus,
        congregation: Bool = false,
        atMosque: Bool = false,
        travelling: Bool = false,
        now: Date = Date()
    ) -> PrayerLog {
        let dayKey = DayKey.string(for: prayerDate, timeZone: timeZone)
        if let existing = existingLog(prayer: prayer, dayKey: dayKey) {
            existing.statusRaw = status.rawValue
            existing.congregation = congregation
            existing.atMosque = atMosque
            existing.travelling = travelling
            existing.loggedAt = now
            try? context.save()
            return existing
        }
        let log = PrayerLog(
            dayKey: dayKey,
            prayer: prayer,
            status: status,
            congregation: congregation,
            atMosque: atMosque,
            travelling: travelling,
            prayerDate: prayerDate,
            loggedAt: now
        )
        context.insert(log)
        try? context.save()
        return log
    }

    /// Removes a log (undo "I prayed").
    func removeLog(_ prayer: Prayer, dayKey: String) {
        if let existing = existingLog(prayer: prayer, dayKey: dayKey) {
            context.delete(existing)
            try? context.save()
        }
    }

    func existingLog(prayer: Prayer, dayKey: String) -> PrayerLog? {
        let raw = prayer.rawValue
        let descriptor = FetchDescriptor<PrayerLog>(
            predicate: #Predicate { $0.dayKey == dayKey && $0.prayerRaw == raw }
        )
        return try? context.fetch(descriptor).first
    }

    func logs(forDay date: Date) -> [PrayerLog] {
        let dayKey = DayKey.string(for: date, timeZone: timeZone)
        let descriptor = FetchDescriptor<PrayerLog>(
            predicate: #Predicate { $0.dayKey == dayKey }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func loggedPrayers(forDay date: Date) -> Set<Prayer> {
        Set(logs(forDay: date).map(\.prayer))
    }

    /// Logs within the last `days` days, most-recent first — the analytics feed.
    func recentLogs(days: Int, now: Date = Date()) -> [PrayerLog] {
        let cutoff = Calendar(identifier: .gregorian).date(byAdding: .day, value: -days, to: now) ?? now
        let descriptor = FetchDescriptor<PrayerLog>(
            predicate: #Predicate { $0.prayerDate >= cutoff },
            sortBy: [SortDescriptor(\.prayerDate, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func records(days: Int, now: Date = Date()) -> [PrayerRecord] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return recentLogs(days: days, now: now).map { $0.record(calendar: calendar) }
    }

    /// Erases all logs (Settings → "Delete my prayer history"). Reflections are left intact.
    func deleteAllLogs() {
        let all = (try? context.fetch(FetchDescriptor<PrayerLog>())) ?? []
        for log in all { context.delete(log) }
        try? context.save()
    }

    // MARK: - Reflections

    func reflection(forWeekOf date: Date) -> ReflectionEntry? {
        let key = WeekKey.string(for: date, timeZone: timeZone)
        let descriptor = FetchDescriptor<ReflectionEntry>(
            predicate: #Predicate { $0.weekKey == key }
        )
        return try? context.fetch(descriptor).first
    }

    @discardableResult
    func saveReflection(forWeekOf date: Date, note: String, presence: Int?, now: Date = Date()) -> ReflectionEntry {
        let key = WeekKey.string(for: date, timeZone: timeZone)
        if let existing = reflection(forWeekOf: date) {
            existing.note = note
            existing.presence = presence
            existing.updatedAt = now
            try? context.save()
            return existing
        }
        let entry = ReflectionEntry(weekKey: key, note: note, presence: presence, createdAt: now, updatedAt: now)
        context.insert(entry)
        try? context.save()
        return entry
    }

    func allReflections() -> [ReflectionEntry] {
        let descriptor = FetchDescriptor<ReflectionEntry>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
}
