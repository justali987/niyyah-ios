import SwiftUI

/// The "why these times?" sheet, opened from the Today location chip. It shows and lets the user
/// change the two things that most affect their times — location and calculation method — with a
/// plain explanation of the active method. Advanced controls (offsets, high-latitude rule, custom
/// angles) live in More → Calculation, linked at the bottom. This is the heart of "trust through
/// transparency".
struct MethodLocationSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var showCitySearch = false

    var body: some View {
        @Bindable var settings = model.settings

        NavigationStack {
            Form {
                locationSection(settings: settings)
                methodSection()

                Section {
                    Label(
                        "Times are calculated on your device from the sun's position for your location. If they differ from your local mosque, adjust the method or add a small offset in Calculation settings.",
                        systemImage: "info.circle"
                    )
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
                }

                Section {
                    Button {
                        model.selectedTab = .more
                        dismiss()
                    } label: {
                        Label("Advanced calculation settings", systemImage: "slider.horizontal.3")
                    }
                }
            }
            .navigationTitle("Times & location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showCitySearch) {
                CitySearchView { snapshot in
                    settings.setHome(snapshot)
                }
            }
        }
    }

    @ViewBuilder
    private func locationSection(settings: SettingsStore) -> some View {
        Section("Location") {
            HStack {
                Image(systemName: settings.isTravelling ? "airplane" : "location.fill")
                    .foregroundStyle(NiyyahColor.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text(settings.effectiveLocation.placeName)
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text(sourceLabel(settings))
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }

            if model.location.isAuthorized {
                Button {
                    model.location.requestLocation()
                } label: {
                    Label("Use my current location", systemImage: "location")
                }
            } else {
                Button {
                    model.location.requestPermission()
                } label: {
                    Label("Turn on location", systemImage: "location")
                }
            }

            Button {
                showCitySearch = true
            } label: {
                Label("Search for a city", systemImage: "magnifyingglass")
            }

            if settings.isTravelling {
                Button(role: .destructive) {
                    settings.returnHome()
                } label: {
                    Label("Return home", systemImage: "house")
                }
            }
        }
    }

    @ViewBuilder
    private func methodSection() -> some View {
        @Bindable var settings = model.settings
        Section("Calculation method") {
            Picker("Method", selection: $settings.prayerPreferences.method) {
                ForEach(CalculationMethod.allCases) { method in
                    Text(method.displayName).tag(method)
                }
            }
            Text(settings.prayerPreferences.method.explanation)
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)

            Picker("Asr (madhhab)", selection: $settings.prayerPreferences.madhhab) {
                ForEach(Madhhab.allCases) { madhhab in
                    Text(madhhab.displayName).tag(madhhab)
                }
            }
        }
    }

    private func sourceLabel(_ settings: SettingsStore) -> LocalizedStringKey {
        if settings.isTravelling { return "Travel location" }
        return settings.effectiveLocation.isManual ? "Chosen city" : "Current location"
    }
}
