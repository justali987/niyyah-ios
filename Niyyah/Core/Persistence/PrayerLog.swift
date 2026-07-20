import Foundation
import SwiftData

/// How a logged prayer was performed, relative to its time. Deliberately only two positive states —
/// there is no stored "missed": a prayer simply has no log, and the app never renders absence as a
/// red mark. (`congregation` / `atMosque` / `travelling` are independent flags on the log.)
enum PrayerStatus: String, Codable, CaseIterable, Sendable, Identifiable {
    case onTime
    case late

    var id: String { rawValue }
}

/// A single logged prayer. One row per (day, prayer) — re-logging updates the existing row. Stored
/// locally with SwiftData; never leaves the device (see README §Privacy).
@Model
final class PrayerLog {
    /// Local civil day the prayer belongs to, "yyyy-MM-dd", used for grouping and dedupe.
    var dayKey: String
    /// `Prayer.rawValue`.
    var prayerRaw: String
    /// `PrayerStatus.rawValue`.
    var statusRaw: String
    var congregation: Bool
    var atMosque: Bool
    var travelling: Bool
    /// The scheduled time of the prayer this log refers to.
    var prayerDate: Date
    /// When the user tapped "I prayed".
    var loggedAt: Date

    init(
        dayKey: String,
        prayer: Prayer,
        status: PrayerStatus,
        congregation: Bool = false,
        atMosque: Bool = false,
        travelling: Bool = false,
        prayerDate: Date,
        loggedAt: Date
    ) {
        self.dayKey = dayKey
        self.prayerRaw = prayer.rawValue
        self.statusRaw = status.rawValue
        self.congregation = congregation
        self.atMosque = atMosque
        self.travelling = travelling
        self.prayerDate = prayerDate
        self.loggedAt = loggedAt
    }

    var prayer: Prayer { Prayer(rawValue: prayerRaw) ?? .fajr }
    var status: PrayerStatus { PrayerStatus(rawValue: statusRaw) ?? .onTime }

    /// A pure, `Sendable` snapshot for analytics — keeps the pattern math free of SwiftData so it can
    /// be unit-tested without a model container.
    func record(calendar: Calendar) -> PrayerRecord {
        PrayerRecord(
            prayer: prayer,
            status: status,
            congregation: congregation,
            atMosque: atMosque,
            travelling: travelling,
            prayerDate: prayerDate,
            weekday: calendar.component(.weekday, from: prayerDate),
            dayKey: dayKey
        )
    }
}

/// Value-type view of a logged prayer used by `JourneyAnalytics`. No SwiftData, no reference
/// semantics — trivially testable.
struct PrayerRecord: Equatable, Sendable {
    let prayer: Prayer
    let status: PrayerStatus
    let congregation: Bool
    let atMosque: Bool
    let travelling: Bool
    let prayerDate: Date
    /// `Calendar.component(.weekday)` — 1 = Sunday … 7 = Saturday.
    let weekday: Int
    let dayKey: String
}

/// Centralised "which civil day is this" key so logs, dedupe and analytics all agree.
enum DayKey {
    static func string(for date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
