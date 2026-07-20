import SwiftUI

/// Full transparency and control over how times are computed: method (with custom angles), madhhab,
/// high-latitude rule, per-prayer offsets, and elevation — with a live preview of today's times that
/// updates as you change anything. This is where "trust through transparency" is fully realised.
struct CalculationSettingsView: View {
    @Environment(AppModel.self) private var model

    private var settings: SettingsStore { model.settings }

    var body: some View {
        @Bindable var settings = model.settings

        Form {
            Section("Today's times here") {
                previewList
            }

            Section("Method") {
                Picker("Method", selection: $settings.prayerPreferences.method) {
                    ForEach(CalculationMethod.allCases) { Text($0.displayName).tag($0) }
                }
                Text(settings.prayerPreferences.method.explanation)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }

            if settings.prayerPreferences.method == .custom {
                Section("Custom angles") {
                    Stepper(value: $settings.prayerPreferences.customFajrAngle, in: 10...25, step: 0.5) {
                        Text("Fajr angle: \(settings.prayerPreferences.customFajrAngle, specifier: "%.1f")°")
                    }
                    Stepper(value: $settings.prayerPreferences.customIshaAngle, in: 10...25, step: 0.5) {
                        Text("Isha angle: \(settings.prayerPreferences.customIshaAngle, specifier: "%.1f")°")
                    }
                }
            }

            Section("Asr (madhhab)") {
                Picker("Asr", selection: $settings.prayerPreferences.madhhab) {
                    ForEach(Madhhab.allCases) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section {
                Picker("High-latitude rule", selection: $settings.prayerPreferences.highLatitudeRule) {
                    ForEach(HighLatitudeRule.allCases) { Text($0.displayName).tag($0) }
                }
            } header: {
                Text("High latitudes")
            } footer: {
                Text("Only affects Fajr and Isha at far-northern or far-southern latitudes in summer, where the sun doesn't dip far enough for the usual angles.")
            }

            Section {
                ForEach(Prayer.salah) { prayer in
                    Stepper(value: offsetBinding(prayer), in: -30...30) {
                        HStack {
                            Text(prayer.displayNameKey)
                            Spacer()
                            Text(offsetLabel(prayer)).foregroundStyle(NiyyahColor.textSecondary)
                        }
                    }
                }
            } header: {
                Text("Manual offsets")
            } footer: {
                Text("Nudge any prayer by a few minutes to match a timetable you trust.")
            }

            Section {
                Button("Reset offsets & advanced settings") { reset() }
                    .foregroundStyle(NiyyahColor.attention)
            }
        }
        .navigationTitle("Calculation")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }

    private var previewList: some View {
        let timetable = model.prayerTimes.todayTimetable
        let tz = settings.effectiveLocation.timeZone
        return ForEach(Prayer.allCases) { prayer in
            HStack {
                Image(systemName: prayer.symbolName)
                    .foregroundStyle(NiyyahColor.textTertiary)
                    .frame(width: 22)
                Text(prayer.displayNameKey)
                Spacer()
                Text(PrayerTimeFormatter.time(timetable.time(for: prayer), timeZone: tz, locale: settings.locale))
                    .font(NiyyahFont.prayerTime)
                    .foregroundStyle(NiyyahColor.textPrimary)
            }
        }
    }

    private func offsetBinding(_ prayer: Prayer) -> Binding<Int> {
        Binding(
            get: { model.settings.prayerPreferences.manualOffsets[prayer] ?? 0 },
            set: { newValue in
                var prefs = model.settings.prayerPreferences
                if newValue == 0 { prefs.manualOffsets[prayer] = nil } else { prefs.manualOffsets[prayer] = newValue }
                model.settings.prayerPreferences = prefs
            }
        )
    }

    private func offsetLabel(_ prayer: Prayer) -> String {
        let value = settings.prayerPreferences.manualOffsets[prayer] ?? 0
        if value == 0 { return "0 min" }
        return value > 0 ? "+\(value) min" : "\(value) min"
    }

    private func reset() {
        var prefs = settings.prayerPreferences
        prefs.manualOffsets = [:]
        prefs.elevation = 0
        prefs.highLatitudeRule = .middleOfNight
        model.settings.prayerPreferences = prefs
        Haptics.light()
    }
}

#Preview {
    NavigationStack { CalculationSettingsView() }
        .environment(AppModel.preview)
}
