import SwiftUI

/// Family settings, always reached through `ParentGateView`. Grouped-list styling matches `MoreView`.
struct FamilySettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var settings = model.settings

        List {
            Section {
                Picker(selection: $settings.familyPreferences.dailyLimitMinutes) {
                    ForEach(FamilyPreferences.limitOptions, id: \.self) { minutes in
                        Text(limitLabel(minutes)).tag(minutes)
                    }
                } label: {
                    Label("Daily limit", systemImage: "hourglass")
                }

                Button {
                    model.familyWatch.resetToday(timeZone: settings.effectiveLocation.timeZone)
                    Haptics.success()
                } label: {
                    Label("Give more time today", systemImage: "plus.circle")
                }
                .tint(NiyyahColor.accent)
            } header: {
                Text("Screen time")
            } footer: {
                Text("The limit counts only what is actually watched, resets at midnight, and stops a clip mid-way when it runs out. \"Give more time today\" clears today's count once, without changing the limit.")
            }

            Section {
                Toggle(isOn: $settings.familyPreferences.requirePrayerLogged) {
                    Label("Open after today's prayer", systemImage: "checkmark.seal")
                }
                .disabled(!settings.trackingEnabled)
            } footer: {
                if settings.trackingEnabled {
                    Text("When on, the shelf stays closed until at least one of today's prayers has been logged.")
                } else {
                    Text("Needs prayer logging, which is switched off under More › Privacy.")
                }
            }

            Section {
                Picker(selection: $settings.familyPreferences.ageFilter) {
                    ForEach(ClipAgeFilter.allCases) { filter in
                        Text(filter.displayName).tag(filter)
                    }
                } label: {
                    Label("Shown ages", systemImage: "figure.and.child.holdinghands")
                }

                Toggle(isOn: $settings.familyPreferences.narrationEnabled) {
                    Label("Read captions aloud", systemImage: "speaker.wave.2")
                }
            } header: {
                Text("Clips")
            } footer: {
                Text("Narration uses the device's own voice and stays on the device. Arabic phrases are shown on screen but never read by the synthetic voice.")
            }

            Section {
                Toggle(isOn: $settings.familyPreferences.isEnabled) {
                    Label("Family section", systemImage: "figure.2.and.child.holdinghands")
                }
            } footer: {
                Text("Turning this off hides the Family card and shelf entirely. Nothing is deleted — turning it back on restores everything as it was.")
            }
        }
        .navigationTitle("Family settings")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }

    private func limitLabel(_ minutes: Int) -> String {
        minutes == 0 ? String(localized: "No limit") : String(localized: "\(minutes) minutes")
    }
}

#Preview {
    NavigationStack {
        FamilySettingsView()
            .environment(AppModel.preview)
    }
}
