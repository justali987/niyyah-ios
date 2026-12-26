import CryptoKit
import Foundation

/// One prayer-time adhan alarm, planned but not yet registered with the system.
struct PlannedAdhanAlarm: Equatable, Sendable, Identifiable {

    /// The id of the at-time notification this alarm speaks *instead of*.
    ///
    /// Deliberately the same string `NotificationPlanner` builds (`"<day>.<prayer>.atTime"`) rather
    /// than a key of its own. The two systems fire at the same instant from the same preference, so
    /// one of them has to be silent or the prayer arrives twice — and matching on a shared key is
    /// what lets `NotificationScheduler` silence exactly the notifications an alarm was actually
    /// accepted for, and only those. A key no alarm got is left making its own sound.
    let key: String

    let prayer: Prayer
    let fireDate: Date

    /// AlarmKit identifies alarms by `UUID`, and this derives one from `key` so re-planning is
    /// idempotent — the same day and prayer always yields the same alarm, as with the notification
    /// ids. See `AdhanAlarmPlanner.alarmID`.
    var id: UUID { AdhanAlarmPlanner.alarmID(for: key) }
}

/// Pure, deterministic planning of which prayer times get a full-adhan alarm.
///
/// **Why alarms exist alongside notifications.** Reported from a device: the adhan plays for about
/// seven seconds unless the app is open, while a competing app plays it in full. The cause is not
/// the clip — it is 18.2 seconds against Apple's documented cap of *"less than 30 seconds"* — but
/// the delivery: iOS stops a notification sound when its banner retracts, which on an unlocked
/// phone is after a few seconds. No notification sound, of any length, survives that.
///
/// An alarm is a different facility. Apple's own description: an alarm *"overrides both a device's
/// focus and silent mode, if necessary"*, it is scheduled by the system so it fires with the app
/// closed, and it alerts until a person stops it. That is the mechanism the established adhan apps
/// ship as a separate "alarm" feature, and since iOS 26 `AlarmKit` opens it to third-party apps.
///
/// Kept free of `AlarmKit` so the decision of *what* to schedule is testable on any simulator,
/// including the pre-iOS-26 ones CI runs — only `AdhanAlarmScheduler` touches the framework. This is
/// the same split `NotificationPlanner` and `NotificationScheduler` already use.
enum AdhanAlarmPlanner {

    /// How far ahead to schedule.
    ///
    /// Ten is two days of the five prayers, deliberately short of the seven days of notifications.
    /// Apple documents no per-app alarm limit in the `AlarmKit` reference, and an undocumented cap
    /// that silently drops the overflow would be indistinguishable from a bug, so this asks for
    /// little and refreshes often — `reschedule` runs on every foreground. If someone leaves the app
    /// unopened past the window the alarms lapse and the ordinary notifications, planned a full week
    /// out, keep sounding: the feature degrades to today's behaviour rather than to silence.
    ///
    /// Worth raising once a device has confirmed what the real limit is.
    static let defaultLimit = 10

    /// - Parameter isEnabled: the user's own full-adhan-alarm switch, already combined with
    ///   whatever else the caller requires (the athan toggle, iOS 26 being present at all).
    static func plan(
        timetables: [PrayerTimetable],
        preferences: NotificationPreferences,
        isEnabled: Bool,
        timeZone: TimeZone,
        now: Date,
        limit: Int = defaultLimit
    ) -> [PlannedAdhanAlarm] {
        // Every gate the at-time notification passes, and then the alarm's own. An alarm is a
        // louder version of that notification, not a second independent reminder, so it must never
        // be the thing that survives after someone switches prayer alerts off.
        guard isEnabled, preferences.isEnabled, preferences.notifyAtTime else { return [] }

        var planned: [PlannedAdhanAlarm] = []
        for timetable in timetables {
            let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
            for prayer in Prayer.salah where preferences.enabledPrayers.contains(prayer) {
                let time = timetable.time(for: prayer)
                guard time > now else { continue }
                planned.append(
                    PlannedAdhanAlarm(
                        key: "\(dayKey).\(prayer.rawValue).atTime",
                        prayer: prayer,
                        fireDate: time
                    )
                )
            }
        }

        return Array(
            planned
                .sorted { $0.fireDate < $1.fireDate }
                .prefix(max(0, limit))
        )
    }

    /// A stable `UUID` for a planning key.
    ///
    /// `UUID(uuidString:)` cannot be used — the key is not UUID-shaped — and a fresh `UUID()` per
    /// plan would make every reschedule register a new set of alarms, so cancelling the previous set
    /// would depend on bookkeeping that a reinstall or a crash could lose. Hashing the key instead
    /// means the identity *is* the day and prayer: scheduling twice overwrites rather than
    /// duplicates, and nothing has to be remembered between launches.
    ///
    /// SHA-256 truncated to sixteen bytes, with the version and variant bits set so the result is a
    /// well-formed v5-style UUID rather than arbitrary bytes in a UUID's clothing. Not a security
    /// boundary — just a collision-resistant name.
    static func alarmID(for key: String) -> UUID {
        var digest = Array(SHA256.hash(data: Data(key.utf8)).prefix(16))
        digest[6] = (digest[6] & 0x0F) | 0x50
        digest[8] = (digest[8] & 0x3F) | 0x80
        return UUID(uuid: (
            digest[0], digest[1], digest[2], digest[3],
            digest[4], digest[5], digest[6], digest[7],
            digest[8], digest[9], digest[10], digest[11],
            digest[12], digest[13], digest[14], digest[15]
        ))
    }
}
