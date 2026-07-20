import AppIntents
import Foundation

/// App Intents / Shortcuts. "Show next prayer" answers entirely from the shared context (no app
/// launch). "Start prayer focus" and "Log …" open the app and leave a pending command in the App
/// Group for `AppModel` to pick up — avoiding cross-process SwiftData writes.

/// A Shortcuts-friendly mirror of `Prayer` (the engine's `Prayer` stays free of the AppIntents
/// dependency). Only the five loggable salah.
enum PrayerAppEnum: String, AppEnum {
    case fajr, dhuhr, asr, maghrib, isha

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Prayer" }
    static var caseDisplayRepresentations: [PrayerAppEnum: DisplayRepresentation] {
        [
            .fajr: "Fajr",
            .dhuhr: "Dhuhr",
            .asr: "Asr",
            .maghrib: "Maghrib",
            .isha: "Isha"
        ]
    }

    var prayer: Prayer { Prayer(rawValue: rawValue) ?? .fajr }
}

/// "When is the next prayer?" — computed from the shared context, returned as spoken/visible dialog.
struct NextPrayerIntent: AppIntent {
    static var title: LocalizedStringResource { "Show next prayer" }
    static var description: IntentDescription { "Tells you the next prayer and how long until it." }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = SharedStore().contextOrDefault()
        let engine = NiyyahEngine()
        let now = Date()
        let next = engine.nextPrayer(now: now, context: context)
        let timeString = PrayerTimeFormatter.time(next.time, timeZone: context.location.timeZone)
        let remaining = PrayerTimeFormatter.countdown(next.time.timeIntervalSince(now))
        return .result(dialog: "The next prayer is \(next.prayer.englishName) at \(timeString), in \(remaining).")
    }
}

/// Opens the app straight into a Prayer Focus session.
struct StartFocusIntent: AppIntent {
    static var title: LocalizedStringResource { "Start prayer focus" }
    static var description: IntentDescription { "Opens Niyyah and begins a calm Prayer Focus session." }
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: AppGroup.identifier) ?? .standard
        defaults.set(PendingCommand.startFocus, forKey: PendingCommand.key)
        return .result()
    }
}

/// Opens the app and pre-opens the log sheet for the chosen prayer.
struct LogPrayerIntent: AppIntent {
    static var title: LocalizedStringResource { "Log a prayer" }
    static var description: IntentDescription { "Opens Niyyah to log the prayer you performed." }
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Prayer")
    var prayer: PrayerAppEnum

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: AppGroup.identifier) ?? .standard
        defaults.set("\(PendingCommand.logPrefix)\(prayer.prayer.rawValue)", forKey: PendingCommand.key)
        return .result()
    }
}
