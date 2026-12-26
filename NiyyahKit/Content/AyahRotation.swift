import Foundation

/// Which ayah belongs to which hour.
///
/// **Deterministic, with no stored position.** The app and the widget extension are separate
/// processes that cannot see each other's memory, and a widget timeline is built ahead of time for
/// hours that have not happened yet. Anything remembering "where we got to" would have to be
/// written, read and reconciled across both; deriving the answer from the clock instead means both
/// processes reach it independently and always agree.
///
/// **Every ayah before any repeat.** The obvious `hour % count` walks the list in order, so the
/// Lock Screen would read down the selection like a table of contents. Multiplying by a step that
/// is coprime with the count still visits every entry exactly once per cycle — no repeats, no gaps
/// — while consecutive hours land far apart. The step is taken near the golden ratio of the count,
/// which spreads the sequence about as evenly as a single multiplier can.
public enum AyahRotation {

    /// Whole hours since 1970. Deliberately not calendar hours: this needs to be the same number in
    /// every time zone, so that crossing one does not re-show the ayah just seen.
    public static func hourIndex(_ date: Date) -> Int {
        Int((date.timeIntervalSince1970 / 3600).rounded(.down))
    }

    /// The multiplier used to walk the list. Coprime with `count`, so the walk is a full cycle.
    public static func step(for count: Int) -> Int {
        guard count > 2 else { return 1 }
        var candidate = max(1, Int((Double(count) * 0.6180339887498949).rounded()))
        while candidate < count {
            if greatestCommonDivisor(candidate, count) == 1 { return candidate }
            candidate += 1
        }
        // Unreachable for count > 2 — count - 1 is always coprime with count — but a rotation that
        // simply reads in order beats one that traps.
        return 1
    }

    static func greatestCommonDivisor(_ a: Int, _ b: Int) -> Int {
        b == 0 ? abs(a) : greatestCommonDivisor(b, a % b)
    }

    /// The index into a list of `count` items for the hour containing `date`, or `nil` when there is
    /// nothing to show.
    public static func position(at date: Date, count: Int) -> Int? {
        guard count > 0 else { return nil }
        let raw = hourIndex(date) * step(for: count)
        // Swift's `%` keeps the sign of the dividend, and `hourIndex` is negative before 1970.
        return ((raw % count) + count) % count
    }

    /// The ayah for the hour containing `date`.
    ///
    /// Rotates over what is actually cached rather than over the full selection, so the hours before
    /// the cache has finished filling show a real ayah instead of a blank. The consequence is that
    /// the ayah on a given hour shifts while the cache is still growing; it settles once the
    /// selection is complete, and an unfamiliar ayah is a better first run than an empty widget.
    public static func ayah(at date: Date, from cached: [CachedAyah]) -> CachedAyah? {
        guard let index = position(at: date, count: cached.count) else { return nil }
        return cached[index]
    }

    /// The top of the next hour — when the widget's current entry stops being right.
    public static func nextChange(after date: Date) -> Date {
        Date(timeIntervalSince1970: Double(hourIndex(date) + 1) * 3600)
    }

    /// The hour marks a timeline should carry, starting with the hour `date` falls in.
    ///
    /// WidgetKit asks for entries in advance and then decides for itself when to ask again, so a
    /// timeline that stopped at "now" would leave the Lock Screen showing a stale ayah if the
    /// system declined to refresh. Handing it a day of hours means the rotation keeps working
    /// whatever the system's refresh budget does.
    public static func hourMarks(from date: Date, count: Int = 24) -> [Date] {
        let start = Double(hourIndex(date)) * 3600
        return (0..<max(1, count)).map { Date(timeIntervalSince1970: start + Double($0) * 3600) }
    }
}
