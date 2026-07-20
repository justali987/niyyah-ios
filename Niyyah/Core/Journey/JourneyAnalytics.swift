import Foundation

/// Per-prayer tallies over a window.
struct PrayerStat: Equatable, Sendable {
    var logged = 0
    var late = 0
    var congregation = 0
    var atMosque = 0
    /// Times this prayer was logged on a weekend day (Sat/Sun) vs a weekday.
    var weekendLogged = 0
    var weekdayLogged = 0
}

/// A calm summary of a window of logs. Never a score to beat — just counts the app narrates gently.
struct WeeklySummary: Equatable, Sendable {
    let days: Int
    let byPrayer: [Prayer: PrayerStat]
    let weekendDays: Int
    let weekdayDays: Int

    var totalLogged: Int { byPrayer.values.reduce(0) { $0 + $1.logged } }
    var possible: Int { days * Prayer.salah.count }
    var congregationTotal: Int { byPrayer.values.reduce(0) { $0 + $1.congregation } }
}

/// One calm observation. Expressed as a `kind` (localized by the view) so the analytics stay pure and
/// unit-testable, and so wording can be changed without touching logic. Tone drives colour only.
struct JourneyInsight: Equatable, Sendable, Identifiable {
    enum Tone: Sendable { case positive, gentle, neutral }
    enum Kind: Equatable, Sendable {
        case gentleStart
        case consistent(Prayer)
        case oftenLate(Prayer)
        case weekendStronger(Prayer)
        case congregation(count: Int)
    }

    let kind: Kind
    let tone: Tone

    var id: String {
        switch kind {
        case .gentleStart: "gentleStart"
        case .consistent(let p): "consistent-\(p.rawValue)"
        case .oftenLate(let p): "oftenLate-\(p.rawValue)"
        case .weekendStronger(let p): "weekend-\(p.rawValue)"
        case .congregation: "congregation"
        }
    }
}

/// One day's worth of logged prayers, for the calm 7-day grid (no streaks, no chains).
struct DayColumn: Equatable, Sendable, Identifiable {
    let date: Date
    let logged: Set<Prayer>
    var id: TimeInterval { date.timeIntervalSince1970 }
}

/// Pure analytics over `PrayerRecord` values. No SwiftData, no UI, no `Date()` reads — everything is
/// passed in (records, `now`, `calendar`), so every branch is directly unit-testable. The wording is
/// deliberately compassionate and never frames absence as failure.
enum JourneyAnalytics {

    /// Sat (7) and Sun (1) in Gregorian `.weekday`. Matches the current UAE working week; documented
    /// as an assumption (see README) rather than made configurable in v1.
    static func isWeekend(_ weekday: Int) -> Bool { weekday == 1 || weekday == 7 }

    static func summary(records: [PrayerRecord], now: Date, days: Int, calendar: Calendar) -> WeeklySummary {
        let cutoffDay = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: now)) ?? now
        let inWindow = records.filter { $0.prayerDate >= cutoffDay }

        var byPrayer: [Prayer: PrayerStat] = [:]
        for record in inWindow where record.prayer.isSalah {
            var stat = byPrayer[record.prayer] ?? PrayerStat()
            stat.logged += 1
            if record.status == .late { stat.late += 1 }
            if record.congregation { stat.congregation += 1 }
            if record.atMosque { stat.atMosque += 1 }
            if isWeekend(record.weekday) { stat.weekendLogged += 1 } else { stat.weekdayLogged += 1 }
            byPrayer[record.prayer] = stat
        }

        var weekendDays = 0
        var weekdayDays = 0
        for offset in 0..<days {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: now) else { continue }
            if isWeekend(calendar.component(.weekday, from: date)) { weekendDays += 1 } else { weekdayDays += 1 }
        }

        return WeeklySummary(days: days, byPrayer: byPrayer, weekendDays: weekendDays, weekdayDays: weekdayDays)
    }

    static func insights(summary: WeeklySummary) -> [JourneyInsight] {
        // Too little to say anything meaningful yet — encourage, don't measure.
        guard summary.totalLogged >= 3 else {
            return [JourneyInsight(kind: .gentleStart, tone: .neutral)]
        }

        var insights: [JourneyInsight] = []

        // Most consistent prayer (>= 70% of days), if any.
        if let best = summary.byPrayer
            .filter({ Double($0.value.logged) / Double(max(1, summary.days)) >= 0.7 })
            .max(by: { $0.value.logged < $1.value.logged }) {
            insights.append(JourneyInsight(kind: .consistent(best.key), tone: .positive))
        }

        // A prayer often logged late (>= half of its logs), if any — offered as a gentle nudge.
        if let late = summary.byPrayer
            .filter({ $0.value.logged >= 3 && Double($0.value.late) / Double($0.value.logged) >= 0.5 })
            .max(by: { $0.value.late < $1.value.late }) {
            insights.append(JourneyInsight(kind: .oftenLate(late.key), tone: .gentle))
        }

        // Weekend-stronger pattern for Fajr (the classic example), if the gap is clear.
        if let fajr = summary.byPrayer[.fajr], summary.weekendDays > 0, summary.weekdayDays > 0 {
            let weekendRate = Double(fajr.weekendLogged) / Double(summary.weekendDays)
            let weekdayRate = Double(fajr.weekdayLogged) / Double(summary.weekdayDays)
            if weekendRate - weekdayRate >= 0.25 {
                insights.append(JourneyInsight(kind: .weekendStronger(.fajr), tone: .neutral))
            }
        }

        // Congregation appreciation.
        if summary.congregationTotal > 0 {
            insights.append(JourneyInsight(kind: .congregation(count: summary.congregationTotal), tone: .positive))
        }

        return Array(insights.prefix(4))
    }

    static func dayGrid(records: [PrayerRecord], now: Date, days: Int, calendar: Calendar) -> [DayColumn] {
        (0..<days).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: now) else { return nil }
            let key = DayKey.string(for: date, timeZone: calendar.timeZone)
            let logged = Set(records.filter { $0.dayKey == key && $0.prayer.isSalah }.map(\.prayer))
            return DayColumn(date: calendar.startOfDay(for: date), logged: logged)
        }
    }
}
