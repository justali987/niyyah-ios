import AppIntents

/// Registers Niyyah's Shortcuts so they're available in the Shortcuts app and via Siri without any
/// setup. Phrases must include `\(.applicationName)`.
struct NiyyahShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NextPrayerIntent(),
            phrases: [
                "Show next prayer in \(.applicationName)",
                "When is the next prayer in \(.applicationName)",
                "Next prayer in \(.applicationName)"
            ],
            shortTitle: "Next prayer",
            systemImageName: "sun.horizon"
        )
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "Start prayer focus in \(.applicationName)",
                "Begin a quiet moment in \(.applicationName)"
            ],
            shortTitle: "Prayer focus",
            systemImageName: "moon.circle"
        )
        AppShortcut(
            intent: LogPrayerIntent(),
            phrases: [
                "Log a prayer in \(.applicationName)"
            ],
            shortTitle: "Log prayer",
            systemImageName: "checkmark.seal"
        )
    }
}
