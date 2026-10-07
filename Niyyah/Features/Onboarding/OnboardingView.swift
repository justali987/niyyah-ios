import SwiftUI

/// A calm, four-step first run. Each permission is requested only on the step that needs it (location,
/// then notifications), and every step can proceed — location and notifications are both skippable,
/// with the manual city-search path always available. No account, no email, no data collection.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var step: Step = .welcome
    @State private var showCitySearch = false
    @State private var requestingNotifications = false

    enum Step: Int, CaseIterable {
        case welcome, location, method, notifications
    }

    var body: some View {
        VStack(spacing: 0) {
            progress
            ScrollView {
                content
                    .padding(.horizontal, Spacing.screenMargin)
                    .padding(.top, Spacing.xl)
            }
            footer
        }
        .background(
            NiyyahColor.canvas
                .overlay(alignment: .top) {
                    ArchMotif()
                        .stroke(NiyyahColor.accent.opacity(0.06), lineWidth: 1.5)
                        .frame(width: 260, height: 200)
                        .offset(y: -60)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea()
        )
        .sheet(isPresented: $showCitySearch) {
            CitySearchView { snapshot in
                model.settings.setHome(snapshot)
                model.prayerTimes.refresh()
            }
        }
    }

    // MARK: - Steps

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome: welcomeStep
        case .location: locationStep
        case .method: methodStep
        case .notifications: notificationsStep
        }
    }

    private var welcomeStep: some View {
        VStack(spacing: Spacing.lg) {
            GlowBehind(tint: NiyyahColor.accent, diameter: 168) {
                EightPointStar()
                    .stroke(NiyyahColor.accent, lineWidth: 1.5)
                    .frame(width: 84, height: 84)
            }
            .padding(.bottom, Spacing.xs)

            Text("Rahmah")
                .font(.system(.largeTitle, design: .serif).weight(.medium))
                .foregroundStyle(NiyyahColor.textPrimary)

            Text("A calm, private companion for your five daily prayers.")
                .font(NiyyahFont.body)
                .foregroundStyle(NiyyahColor.textSecondary)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: Spacing.sm) {
                principle("hand.raised", "Private by default", "No account. Your prayers and settings stay on your device.")
                principle("bell.slash", "No ads, no noise", "No feed, no guilt, no gamified streaks.")
                principle("checkmark.seal", "Transparent times", "See and adjust the calculation method and location anytime.")
            }
            .padding(.top, Spacing.md)
        }
    }

    private var locationStep: some View {
        stepScaffold(
            symbol: "location.circle",
            title: "Where are you?",
            message: "Rahmah uses your location to calculate accurate prayer times and the Qibla direction on your device. To show your city's name, iOS sends your coordinates to Apple's geocoding service. Rahmah has no server."
        ) {
            VStack(spacing: Spacing.sm) {
                if let home = model.settings.home {
                    resolvedRow(text: home.placeName, systemImage: "checkmark.circle.fill")
                } else if model.location.isResolving {
                    HStack { ProgressView(); Text("Finding your location…").foregroundStyle(NiyyahColor.textSecondary) }
                }

                if model.location.isDenied {
                    Text("Location is off. You can search for your city instead, or enable location in Settings.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.attention)
                        .multilineTextAlignment(.center)
                }

                Button {
                    model.location.requestPermission()
                } label: {
                    Label("Use my location", systemImage: "location.fill")
                }
                .buttonStyle(PrimaryButtonStyle())

                Button {
                    showCitySearch = true
                } label: {
                    Label("Choose a city instead", systemImage: "magnifyingglass")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private var methodStep: some View {
        @Bindable var settings = model.settings
        return stepScaffold(
            symbol: "checkmark.seal",
            title: "Your calculation method",
            message: "Different regions use slightly different conventions. You can change this anytime — it's always shown on your Today screen."
        ) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Picker("Method", selection: $settings.prayerPreferences.method) {
                    ForEach(CalculationMethod.allCases) { method in
                        Text(method.displayName).tag(method)
                    }
                }
                .pickerStyle(.menu)
                .tint(NiyyahColor.accent)

                Text(settings.prayerPreferences.method.explanation)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)

                Picker("Asr", selection: $settings.prayerPreferences.madhhab) {
                    ForEach(Madhhab.allCases) { madhhab in
                        Text(madhhab.displayName).tag(madhhab)
                    }
                }
                .pickerStyle(.menu)
                .tint(NiyyahColor.accent)
            }
            .padding(Spacing.md)
            .background(NiyyahColor.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        }
    }

    private var notificationsStep: some View {
        stepScaffold(
            symbol: "bell.badge",
            title: "Gentle reminders",
            message: "Optional, quiet notifications at prayer time — or a little before, to prepare. You choose which prayers, and you can turn these off whenever you like."
        ) {
            VStack(spacing: Spacing.sm) {
                if model.settings.notificationPreferences.isEnabled {
                    resolvedRow(text: "Reminders are on", systemImage: "checkmark.circle.fill")
                }
                Button {
                    Task { await enableNotifications() }
                } label: {
                    if requestingNotifications {
                        ProgressView().tint(NiyyahColor.onAccent)
                    } else {
                        Label("Enable reminders", systemImage: "bell.fill")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(requestingNotifications)
            }
        }
    }

    // MARK: - Chrome

    private var progress: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(Step.allCases, id: \.rawValue) { s in
                Capsule()
                    .fill(s.rawValue <= step.rawValue ? NiyyahColor.accent : NiyyahColor.hairline)
                    .frame(height: 4)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.md)
    }

    private var footer: some View {
        VStack(spacing: Spacing.xs) {
            Button(step == .notifications ? "Begin" : "Continue") {
                advance()
            }
            .buttonStyle(PrimaryButtonStyle())

            if step != .welcome && step != .notifications {
                Button("Skip for now") { advance() }
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
            } else if step == .notifications {
                Button("Not now") { finish() }
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.md)
        .background(NiyyahColor.canvas)
    }

    // MARK: - Helpers

    private func stepScaffold<Body: View>(
        symbol: String,
        title: LocalizedStringKey,
        message: LocalizedStringKey,
        @ViewBuilder body: () -> Body
    ) -> some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle().fill(NiyyahColor.accentSoft).frame(width: 72, height: 72)
                Image(systemName: symbol).font(.system(size: 30)).foregroundStyle(NiyyahColor.accent)
            }
            Text(title).font(NiyyahFont.heroTitle).foregroundStyle(NiyyahColor.textPrimary).multilineTextAlignment(.center)
            Text(message)
                .font(NiyyahFont.body)
                .foregroundStyle(NiyyahColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            body().padding(.top, Spacing.sm)
        }
    }

    private func principle(_ symbol: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Image(systemName: symbol)
                .foregroundStyle(NiyyahColor.emerald)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(NiyyahFont.cardTitle).foregroundStyle(NiyyahColor.textPrimary)
                Text(detail).font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
            }
        }
    }

    private func resolvedRow(text: String, systemImage: String) -> some View {
        Label(text, systemImage: systemImage)
            .font(NiyyahFont.callout)
            .foregroundStyle(NiyyahColor.emerald)
    }

    private func advance() {
        if let next = Step(rawValue: step.rawValue + 1) {
            withAnimation(.easeInOut) { step = next }
        } else {
            finish()
        }
    }

    private func enableNotifications() async {
        requestingNotifications = true
        let granted = await model.notifications.requestAuthorization()
        requestingNotifications = false
        if granted {
            model.settings.notificationPreferences.isEnabled = true
            await model.rescheduleNotifications()
        }
        finish()
    }

    private func finish() {
        model.settings.onboardingCompleted = true
    }
}

#Preview {
    OnboardingView()
        .environment(AppModel.preview)
}
