import SwiftUI

/// Plain-language account of how Rahmah handles data — the "privacy first" principle, stated where a
/// user can actually read it.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                privacyPoint("iphone", "Everything stays on your device",
                             "Your prayer logs, reflections and settings are stored locally with SwiftData. There is no Rahmah account and no server — nothing is uploaded.")
                // This used to claim location was "never sent anywhere", which was not true: turning
                // a coordinate into a place name uses CLGeocoder, and that is a network call to
                // Apple. Rahmah never receives or stores it, but the claim as written was false —
                // and a privacy-first app in this category cannot afford an inaccurate privacy claim.
                privacyPoint("location", "Location is used, never stored by us",
                             "Your location powers prayer times and the Qibla, and the calculations happen on your device. To show your city's name, iOS asks Apple's geocoding service to turn the coordinates into a place — that request goes to Apple, not to us, and Rahmah keeps no copy. Search for a city instead and no location leaves your phone at all.")
                privacyPoint("rectangle.stack", "Widgets read a shared copy",
                             "Home and Lock Screen widgets read your location and settings from a private App Group container on your device, so they can show the same times.")
                privacyPoint("checkmark.seal", "Tracking is yours to switch off",
                             "Turn off prayer logging any time. Times, Qibla and reminders keep working — only the pattern insights pause.")
                privacyPoint("hand.raised", "No ads, no analytics SDKs, no tracking",
                             "Rahmah has no advertising, no third-party trackers, and no attention-grabbing feed.")
                privacyPoint("book.pages", "The Quran section needs the internet",
                             "Everything else in Rahmah works fully offline. Opening a surah fetches its text, translation and recitation from a free public Quran API (alquran.cloud). If you choose the IndoPak script, the Arabic for that surah comes from a second free API (quran.com) instead. No account, prayer log, or personal data is attached to either request — only the surah number.")
                privacyPoint("mappin.and.ellipse", "Nearby prayer spaces uses OpenStreetMap",
                             "Finding mosques and musallas near you sends your current location coordinates (only, nothing else) to the free OpenStreetMap Overpass API to find what's mapped nearby. This data isn't linked to you or stored by that service in connection with your identity.")
            }
            .padding(Spacing.screenMargin)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Your data")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func privacyPoint(_ symbol: String, _ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Image(systemName: symbol).foregroundStyle(NiyyahColor.emerald).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(NiyyahFont.cardTitle).foregroundStyle(NiyyahColor.textPrimary)
                Text(body).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// About: what the app is, how times are computed (transparently), and an honest note on Islamic
/// content and accuracy.
struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                VStack(spacing: Spacing.xs) {
                    GlowBehind(tint: NiyyahColor.accent, diameter: 130) {
                        EightPointStar().stroke(NiyyahColor.accent, lineWidth: 1.5).frame(width: 64, height: 64)
                    }
                    Text("Rahmah").font(.system(.title, design: .serif).weight(.medium)).foregroundStyle(NiyyahColor.textPrimary)
                    Text("A calm, private daily prayer companion.").font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary)
                }
                .frame(maxWidth: .infinity)

                aboutSection("How times are calculated",
                             "Rahmah computes prayer times on your device from the sun's position for your exact location, using standard astronomical formulas and your chosen calculation method and madhhab. You can see and adjust every input — method, angles, high-latitude rule and per-prayer offsets — under Calculation.")

                aboutSection("A note on accuracy",
                             "Calculated times can differ slightly from a local mosque's published timetable, which may use specific conventions or rounding. If they differ, adjust the method or add a small offset. For religiously significant timing, follow your local authority.")

                aboutSection("Hijri dates & Ramadan",
                             "Hijri dates use the calculated Umm al-Qura calendar and are labelled as such. The real start of a month — and of Ramadan and the Eids — is confirmed locally by moon sighting and can differ by a day.")

                aboutSection("Islamic content",
                             "Reflection prompts and Ramadan cards are original, gentle, and avoid claims that require scholarly interpretation. Where the app cites a hadith, it's the authentic wording with its exact source — never a paraphrase presented as scripture.")
            }
            .padding(Spacing.screenMargin)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func aboutSection(_ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title).font(NiyyahFont.sectionTitle).foregroundStyle(NiyyahColor.textPrimary)
            Text(body).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview("Privacy") { NavigationStack { PrivacyView() } }
#Preview("About") { NavigationStack { AboutView() } }
