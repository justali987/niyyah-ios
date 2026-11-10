import Foundation
import UserNotifications

enum NotificationKind: String, Sendable {
    case atTime
    case preReminder
}

/// A single planned local notification. Stable `id` per (day, prayer, kind) so re-planning is
/// deterministic and idempotent.
struct PlannedNotification: Equatable, Sendable, Identifiable {
    let id: String
    let prayer: Prayer
    let kind: NotificationKind
    let fireDate: Date
    let minutesBefore: Int
}

/// Pure, deterministic planning of which notifications to schedule from a run of daily timetables and
/// the user's preferences. Separated from the scheduling side-effects so it can be unit-tested
/// directly ("notification scheduling logic"). Honours iOS's 64-pending limit via `limit`.
enum NotificationPlanner {
    static func plan(
        timetables: [PrayerTimetable],
        preferences: NotificationPreferences,
        timeZone: TimeZone,
        now: Date,
        limit: Int = 60
    ) -> [PlannedNotification] {
        guard preferences.isEnabled else { return [] }

        var planned: [PlannedNotification] = []
        for timetable in timetables {
            let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
            for prayer in Prayer.salah where preferences.enabledPrayers.contains(prayer) {
                let time = timetable.time(for: prayer)

                if preferences.notifyAtTime, time > now {
                    planned.append(
                        PlannedNotification(
                            id: "\(dayKey).\(prayer.rawValue).atTime",
                            prayer: prayer,
                            kind: .atTime,
                            fireDate: time,
                            minutesBefore: 0
                        )
                    )
                }

                if preferences.preReminderMinutes > 0 {
                    let pre = time.addingTimeInterval(Double(-preferences.preReminderMinutes) * 60)
                    if pre > now {
                        planned.append(
                            PlannedNotification(
                                id: "\(dayKey).\(prayer.rawValue).pre",
                                prayer: prayer,
                                kind: .preReminder,
                                fireDate: pre,
                                minutesBefore: preferences.preReminderMinutes
                            )
                        )
                    }
                }
            }
        }

        return Array(
            planned
                .sorted { $0.fireDate < $1.fireDate }
                .prefix(limit)
        )
    }
}

/// Registers the planned notifications with the system. Owns all of the app's notifications, so a
/// reschedule can safely clear and re-add. `@MainActor` for simplicity; all calls are lightweight.
@MainActor
final class NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private let engine = NiyyahEngine()

    func currentStatus() async -> UNAuthorizationStatus {
        // Bridge the completion API so only the Sendable `authorizationStatus` crosses back.
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Recomputes and re-registers notifications for the next `days` days from the shared context.
    /// `athanEnabled` mirrors `SettingsStore.athanEnabled` (an app-level, non-shared preference, so it
    /// isn't part of `SharedPrayerContext`) — when off, at-time notifications fall back to the default
    /// system sound instead of the athan clip, matching the same switch that gates in-app playback.
    func reschedule(
        context: SharedPrayerContext,
        athanEnabled: Bool = true,
        athanVoice: AthanVoice = .default,
        now: Date = Date(),
        days: Int = 7
    ) async {
        center.removeAllPendingNotificationRequests()
        guard context.notifications.isEnabled else { return }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = context.location.timeZone

        let timetables: [PrayerTimetable] = (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { return nil }
            return engine.timetable(for: date, context: context)
        }

        let planned = NotificationPlanner.plan(
            timetables: timetables,
            preferences: context.notifications,
            timeZone: context.location.timeZone,
            now: now
        )

        for item in planned {
            let content = UNMutableNotificationContent()
            let name = String(localized: String.LocalizationValue(item.prayer.englishName))
            content.title = name
            switch item.kind {
            case .atTime:
                content.body = String(localized: "It's time for \(name).")
                // The at-time notification IS the call to prayer for anyone who isn't already in the
                // app when it fires — see AthanPlayer's doc comment for why the full recitation can
                // only play in-app. This is a short (<30s, Apple's hard cap for custom notification
                // sounds — anything longer silently falls back to the default chime) trimmed clip in a
                // notification-compatible format (WAV; iOS doesn't accept mp3 here).
                content.sound = (athanEnabled ? Self.athanNotificationSound(for: item.prayer, voice: athanVoice) : nil) ?? .default
            case .preReminder:
                content.body = String(localized: "\(name) in \(item.minutesBefore) minutes — time to prepare.")
                content.sound = .default
            }

            var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.fireDate)
            components.timeZone = context.location.timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                center.add(request) { _ in continuation.resume() }
            }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// A short (<30s) athan clip bundled specifically as a notification sound — a *different* file
    /// from `AthanPlayer`'s: iOS local notifications only accept Linear PCM in WAV/AIFF/CAF (not mp3),
    /// and silently fall back to the default chime for anything 30 seconds or longer, so this has to
    /// be its own pre-trimmed, pre-converted asset rather than reusing the in-app playback file.
    ///
    /// Per prayer, because Fajr's adhan includes *aṣ-ṣalātu khayrun min an-nawm* and the other four
    /// do not. The notification is also the version most people actually hear at Fajr, since the app
    /// is rarely open at that hour.
    private static func athanNotificationSound(
        for prayer: Prayer, voice: AthanVoice
    ) -> UNNotificationSound? {
        AthanAudio.notificationSoundFilename(for: prayer, voice: voice)
            .map { UNNotificationSound(named: UNNotificationSoundName($0)) }
    }
}
