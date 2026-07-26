import SwiftUI

/// Ramadan mode: Suhoor/Iftar times, an optional fasting-intention aid, and a calm daily reflection
/// card. Outside Ramadan it becomes a gentle countdown with a preview — always available, never
/// forced. The Suhoor "Imsak" time is Fajr minus a small precaution, clearly labelled.
struct RamadanView: View {
    @Environment(AppModel.self) private var model

    /// Minutes before Fajr shown as Imsak (a common precautionary buffer). Labelled, not hidden.
    private let imsakPrecaution = 10

    private var settings: SettingsStore { model.settings }
    private var timeZone: TimeZone { settings.effectiveLocation.timeZone }
    private var timetable: PrayerTimetable { model.prayerTimes.todayTimetable }
    private var isRamadan: Bool { HijriCalendarKit.isRamadan(Date(), timeZone: timeZone) }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                if isRamadan {
                    ramadanHeader
                    timesCard
                    intentionCard
                    dailyCard
                } else {
                    countdownCard
                    previewCard
                    intentionCard
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.vertical, Spacing.md)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Ramadan")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hijriToday: HijriDate { HijriCalendarKit.hijriDate(for: Date(), timeZone: timeZone) }

    private var ramadanHeader: some View {
        VStack(spacing: Spacing.xs) {
            GlowBehind(tint: NiyyahColor.brass, diameter: 150) {
                ZStack {
                    DawnArcs()
                        .stroke(NiyyahColor.brass.opacity(0.35), lineWidth: 1.5)
                        .frame(width: 140, height: 70)
                        .offset(y: 22)
                    Crescent()
                        .fill(NiyyahColor.brass)
                        .frame(width: 44, height: 44)
                }
            }
            Text("Ramadan Mubarak")
                .font(.system(.title2, design: .serif).weight(.medium))
                .foregroundStyle(NiyyahColor.textPrimary)
            Text("Day \(hijriToday.day)")
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.sm)
        .background(
            LinearGradient(
                colors: [NiyyahColor.brass.opacity(0.08), .clear],
                startPoint: .top, endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
        )
    }

    private var timesCard: some View {
        NiyyahSection(title: "Today's fast") {
            NiyyahCard {
                VStack(spacing: Spacing.sm) {
                    timeRow(symbol: "moon.zzz", title: "Suhoor ends (Imsak)", date: timetable.fajr.addingTimeInterval(Double(-imsakPrecaution) * 60), tint: NiyyahColor.accent)
                    Divider().overlay(NiyyahColor.hairline)
                    timeRow(symbol: "sunrise", title: "Fajr", date: timetable.fajr, tint: NiyyahColor.textSecondary)
                    Divider().overlay(NiyyahColor.hairline)
                    timeRow(symbol: "sunset.fill", title: "Iftar (Maghrib)", date: timetable.maghrib, tint: NiyyahColor.brass)
                }
            }
            Text("Imsak is Fajr minus \(imsakPrecaution) minutes, a common precaution. Follow your local mosque if it differs.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
        }
    }

    private func timeRow(symbol: String, title: LocalizedStringKey, date: Date, tint: Color) -> some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: symbol).foregroundStyle(tint).frame(width: 26)
            Text(title).font(NiyyahFont.prayerName).foregroundStyle(NiyyahColor.textPrimary)
            Spacer()
            Text(PrayerTimeFormatter.time(date, timeZone: timeZone, locale: settings.locale))
                .font(NiyyahFont.prayerTime)
                .foregroundStyle(NiyyahColor.textPrimary)
        }
    }

    private var intentionCard: some View {
        NiyyahSection(title: "Intention to fast", subtitle: "The intention is of the heart") {
            HadithCard(hadith: HadithLibrary.intention)
        }
    }

    private var dailyCard: some View {
        let card = SampleContent.ramadanCard(for: Date())
        return NiyyahSection(title: "A moment today") {
            PhotoBackedCard(photoAssetName: card.photoAssetName) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(card.title).font(NiyyahFont.cardTitle).foregroundStyle(.white)
                    Text(card.body)
                        .font(NiyyahFont.body)
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var countdownCard: some View {
        let event = HijriCalendarKit.upcomingEvents(from: Date(), withinDays: 400, timeZone: timeZone)
            .first { $0.kind == .ramadanStart }
        return NiyyahCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Label("Ramadan isn't here yet", systemImage: "moon.stars")
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                if let event {
                    let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: event.date).day ?? 0
                    Text("Around \(days) days away (calculated). Your local authority confirms the start by moon sighting.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }
        }
    }

    private var previewCard: some View {
        NiyyahCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("When Ramadan begins, this becomes your fasting home").font(NiyyahFont.cardTitle).foregroundStyle(NiyyahColor.textPrimary)
                Label("Suhoor and Iftar times", systemImage: "clock").font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
                Label("A gentle intention aid", systemImage: "hand.raised").font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
                Label("A calm daily reflection", systemImage: "leaf").font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
            }
        }
    }
}

#Preview {
    NavigationStack { RamadanView() }
        .environment(AppModel.preview)
}
