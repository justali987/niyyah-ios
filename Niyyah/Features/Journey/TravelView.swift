import SwiftUI

/// Travel mode: a temporary location (with its own time zone) and dates. While active it becomes the
/// effective location for times, Qibla and widgets; "Return home" clears it in one tap. Fine-grained
/// per-prayer offsets live in Calculation settings and are linked here.
struct TravelView: View {
    @Environment(AppModel.self) private var model
    @State private var showCitySearch = false
    @State private var selectedCity: LocationSnapshot?
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()

    private var settings: SettingsStore { model.settings }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                if let travel = settings.travel {
                    activeTravelCard(travel)
                } else {
                    planCard
                }

                homeCard
                offsetsLink
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.vertical, Spacing.md)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Travel")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCitySearch) {
            CitySearchView(title: "Travel destination") { snapshot in
                selectedCity = snapshot
            }
        }
    }

    private func activeTravelCard(_ travel: TravelState) -> some View {
        NiyyahSection(title: "You're travelling") {
            NiyyahCard {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: "airplane.circle.fill").font(.system(size: 28)).foregroundStyle(NiyyahColor.accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(travel.location.placeName).font(NiyyahFont.cardTitle).foregroundStyle(NiyyahColor.textPrimary)
                            Text("\(dateString(travel.startDate)) – \(dateString(travel.endDate))")
                                .font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
                        }
                    }
                    Text("Times, Qibla and widgets are using this location.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                    Button {
                        settings.returnHome()
                        Haptics.light()
                    } label: {
                        Label("Return home", systemImage: "house.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
    }

    private var planCard: some View {
        NiyyahSection(title: "Set a travel location", subtitle: "Temporarily use another city's times") {
            NiyyahCard {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Button {
                        showCitySearch = true
                    } label: {
                        HStack {
                            Image(systemName: "mappin.and.ellipse").foregroundStyle(NiyyahColor.accent)
                            Text(selectedCity?.placeName ?? "Choose a destination")
                                .foregroundStyle(selectedCity == nil ? NiyyahColor.textSecondary : NiyyahColor.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(NiyyahColor.textTertiary)
                        }
                    }
                    .buttonStyle(.plain)

                    Divider().overlay(NiyyahColor.hairline)

                    DatePicker("From", selection: $startDate, displayedComponents: .date)
                        .tint(NiyyahColor.accent)
                    DatePicker("To", selection: $endDate, in: startDate..., displayedComponents: .date)
                        .tint(NiyyahColor.accent)

                    Button("Start travel") {
                        if let city = selectedCity {
                            settings.startTravel(to: city, from: startDate, to: endDate)
                            Haptics.success()
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(selectedCity == nil)
                }
            }
        }
    }

    private var homeCard: some View {
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "house").foregroundStyle(NiyyahColor.textSecondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Home").font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
                    Text(settings.home?.placeName ?? "Not set yet").font(NiyyahFont.prayerName).foregroundStyle(NiyyahColor.textPrimary)
                }
                Spacer()
            }
        }
    }

    private var offsetsLink: some View {
        Button {
            model.selectedTab = .more
        } label: {
            HStack {
                Label("Fine-tune times with offsets", systemImage: "slider.horizontal.3")
                Spacer()
                Image(systemName: "arrow.up.right").font(.system(size: 12, weight: .semibold))
            }
            .font(NiyyahFont.callout)
            .foregroundStyle(NiyyahColor.accent)
        }
        .buttonStyle(.plain)
    }

    private func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = settings.locale
        formatter.setLocalizedDateFormatFromTemplate("dMMM")
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack { TravelView() }
        .environment(AppModel.preview)
}
