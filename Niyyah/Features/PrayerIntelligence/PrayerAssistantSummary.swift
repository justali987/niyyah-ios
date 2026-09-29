import Foundation

/// What Prayer Assistant shows, derived from a `TimelineSnapshot` and nothing else.
///
/// This type calculates no prayer times. It holds none of its own, infers none, and adjusts none —
/// every value here is lifted straight out of a snapshot produced by Rahmah's one prayer engine, the
/// same snapshot the Today screen draws from. `timeUntilNext` is ordinary clock arithmetic between
/// `now` and a marker the engine already decided; it is not an Islamic calculation, and nothing here
/// decides when a prayer begins or ends.
///
/// It exists as a separate value type only so the boundary cases can be tested without standing up
/// SwiftUI: the instant a prayer transitions, the hours after Isha when the next marker belongs to
/// tomorrow, and a timetable too degenerate to describe. Those are the cases worth pinning, and
/// pinning them is how "one source of truth" stops being a promise and becomes something checkable.
struct PrayerAssistantSummary: Equatable, Sendable {

    /// The period the user is in now, as the engine reports it. Nil when the engine has no earlier
    /// marker to anchor to — Prayer Assistant then shows only what is coming, rather than inventing
    /// a current prayer the app does not claim.
    let current: PrayerMoment?

    /// The next marker. Always present: the engine supplies tomorrow's markers precisely so this
    /// never runs out after Isha.
    let next: PrayerMoment

    /// `next.time` minus now. Clamped at zero so a snapshot taken a moment late cannot render a
    /// negative countdown.
    let timeUntilNext: TimeInterval

    init(snapshot: TimelineSnapshot) {
        current = snapshot.current
        next = snapshot.next
        timeUntilNext = max(0, snapshot.timeUntilNext)
    }

    /// True when the next marker belongs to a later day than the current one — after Isha, where
    /// "next" is tomorrow's Fajr. Read from the engine's own `dayOffset` rather than by comparing
    /// clock times, which would get this wrong every time a prayer fell either side of midnight.
    var nextIsTomorrow: Bool {
        guard let current else { return next.dayOffset > 0 }
        return next.dayOffset > current.dayOffset
    }
}
