import Foundation
import SwiftData

/// A private, free-text weekly reflection. This is the whole of Niyyah's "consistency" surface — no
/// streaks, no scores. One entry per ISO week; editing updates it. Local-only.
@Model
final class ReflectionEntry {
    /// ISO year-week key, "yyyy-Www" (e.g. "2026-W30"), for one-per-week semantics.
    var weekKey: String
    var note: String
    /// Optional gentle 1…5 self-check ("How present did you feel?"). Never aggregated competitively.
    var presence: Int?
    var createdAt: Date
    var updatedAt: Date

    init(weekKey: String, note: String, presence: Int? = nil, createdAt: Date, updatedAt: Date) {
        self.weekKey = weekKey
        self.note = note
        self.presence = presence
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

enum WeekKey {
    static func string(for date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        let week = calendar.component(.weekOfYear, from: date)
        let year = calendar.component(.yearForWeekOfYear, from: date)
        return String(format: "%04d-W%02d", year, week)
    }
}
