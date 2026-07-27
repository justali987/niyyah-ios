import Foundation

/// How much has been watched today, and whether there's any left.
///
/// A plain value type with no storage or clock of its own so the daily-limit rule — the one piece of
/// this feature a parent actually relies on — is testable without a simulator, a date freeze, or a
/// running player. `FamilyWatchTracker` below is the thin, untestable-by-nature shell that gives it
/// a `UserDefaults` and a `Date()`.
struct FamilyWatchLedger: Codable, Equatable, Sendable {
    /// The `DayKey` this total belongs to. A different key means a new day, and the total resets.
    var dayKey: String
    var secondsWatched: Double

    static let empty = FamilyWatchLedger(dayKey: "", secondsWatched: 0)

    /// This ledger as it applies to `dayKey` — zeroed if it belongs to an earlier day.
    ///
    /// Rolling over on *read* rather than on a timer is what makes this correct across the cases a
    /// timer misses: the app being closed at midnight, the device being off, or the user flying into
    /// a different time zone. There is nothing to schedule and nothing to miss.
    func normalized(to dayKey: String) -> FamilyWatchLedger {
        self.dayKey == dayKey ? self : FamilyWatchLedger(dayKey: dayKey, secondsWatched: 0)
    }

    func recording(_ seconds: Double, on dayKey: String) -> FamilyWatchLedger {
        var next = normalized(to: dayKey)
        next.secondsWatched += max(0, seconds)
        return next
    }

    /// Seconds left today, or `.infinity` when the parent has chosen no limit (`limitMinutes == 0`).
    /// Never negative — a limit lowered mid-day reads as "none left", not as a negative balance.
    func remainingSeconds(limitMinutes: Int, on dayKey: String) -> Double {
        guard limitMinutes > 0 else { return .infinity }
        let watched = normalized(to: dayKey).secondsWatched
        return max(0, Double(limitMinutes) * 60 - watched)
    }

    func hasTimeLeft(limitMinutes: Int, on dayKey: String) -> Bool {
        remainingSeconds(limitMinutes: limitMinutes, on: dayKey) > 0
    }
}

/// Persists the ledger to the App Group and exposes it as observable state.
///
/// Stored in `UserDefaults`, not SwiftData, on purpose: this is disposable bookkeeping, not part of
/// the user's prayer history. It must not appear in — or survive — "Delete prayer history", and it
/// shouldn't ride the SwiftData container that the App Group entitlement can make fail hard (see the
/// README's `groupContainer` note).
@MainActor
@Observable
final class FamilyWatchTracker {
    private(set) var ledger: FamilyWatchLedger

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private static let storageKey = "niyyah.family.watch.v1"

    init(defaults: UserDefaults? = nil) {
        let resolved = defaults ?? UserDefaults(suiteName: AppGroup.identifier) ?? .standard
        self.defaults = resolved
        if let data = resolved.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(FamilyWatchLedger.self, from: data) {
            ledger = decoded
        } else {
            ledger = .empty
        }
    }

    func record(seconds: Double, timeZone: TimeZone, now: Date = Date()) {
        ledger = ledger.recording(seconds, on: DayKey.string(for: now, timeZone: timeZone))
        persist()
    }

    func remainingSeconds(limitMinutes: Int, timeZone: TimeZone, now: Date = Date()) -> Double {
        ledger.remainingSeconds(limitMinutes: limitMinutes, on: DayKey.string(for: now, timeZone: timeZone))
    }

    func hasTimeLeft(limitMinutes: Int, timeZone: TimeZone, now: Date = Date()) -> Bool {
        remainingSeconds(limitMinutes: limitMinutes, timeZone: timeZone, now: now) > 0
    }

    /// Parent override — "give them a bit more today". Clears today's total only.
    func resetToday(timeZone: TimeZone, now: Date = Date()) {
        ledger = FamilyWatchLedger(dayKey: DayKey.string(for: now, timeZone: timeZone), secondsWatched: 0)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(ledger) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}
