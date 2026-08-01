import SwiftUI
import UserNotifications
import UIKit

/// Reminder preferences: master switch (requesting permission at the moment it's turned on), at-time
/// vs. a "before" nudge, and per-prayer selection. Sunrise is never offered. Changing any of these
/// re-plans notifications automatically (via `settings.revision`).
struct NotificationSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var systemStatus: UNAuthorizationStatus = .notDetermined

    private let preReminderOptions = [0, 5, 10, 15, 20, 30]

    var body: some View {
        @Bindable var settings = model.settings

        Form {
            Section {
                Toggle(isOn: enabledBinding) {
                    Label("Enable reminders", systemImage: "bell.fill")
                }
            } footer: {
                if systemStatus == .denied {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Notifications are turned off for Rahmah in iOS Settings.")
                        Button("Open Settings") { openSystemSettings() }
                            .font(NiyyahFont.caption)
                    }
                }
            }

            if settings.notificationPreferences.isEnabled {
                Section("When") {
                    Toggle("At prayer time", isOn: $settings.notificationPreferences.notifyAtTime)
                    Picker("Remind me before", selection: $settings.notificationPreferences.preReminderMinutes) {
                        ForEach(preReminderOptions, id: \.self) { minutes in
                            Text(minutes == 0 ? "Off" : "\(minutes) minutes").tag(minutes)
                        }
                    }
                }

                Section {
                    ForEach(Prayer.salah) { prayer in
                        Toggle(isOn: prayerBinding(prayer)) {
                            Label { Text(prayer.displayNameKey) } icon: { Image(systemName: prayer.symbolName) }
                        }
                    }
                } header: {
                    Text("Which prayers")
                } footer: {
                    Text("Reminders are quiet by design — no streaks, no nagging.")
                }
            }
        }
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .task { await refreshStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refreshStatus() } }
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { model.settings.notificationPreferences.isEnabled },
            set: { on in Task { await setEnabled(on) } }
        )
    }

    private func prayerBinding(_ prayer: Prayer) -> Binding<Bool> {
        Binding(
            get: { model.settings.notificationPreferences.enabledPrayers.contains(prayer) },
            set: { _ in model.settings.toggleNotification(for: prayer) }
        )
    }

    private func setEnabled(_ on: Bool) async {
        if on {
            let granted = await model.notifications.requestAuthorization()
            await refreshStatus()
            model.settings.notificationPreferences.isEnabled = granted
        } else {
            model.settings.notificationPreferences.isEnabled = false
        }
    }

    private func refreshStatus() async {
        systemStatus = await model.notifications.currentStatus()
    }

    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    NavigationStack { NotificationSettingsView() }
        .environment(AppModel.preview)
}
