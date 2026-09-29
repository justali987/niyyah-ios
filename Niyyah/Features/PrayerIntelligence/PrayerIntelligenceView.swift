import SwiftUI

/// Prayer Intelligence, Milestone 3: the prayer context, read-only.
///
/// Everything on this screen comes from `PrayerTimesProvider.snapshot(at:)` — the same call the
/// Today screen's dial and prayer band make, from the same provider, on the same settings. Prayer
/// Assistant runs no calculation of its own and holds no calculation setting of its own, so it cannot
/// drift from Today: if the user changes method, madhhab or an offset, both screens move together
/// because there is only one thing to move.
///
/// Deliberately still not here: location, prayer spaces, recommendations, notifications. The app
/// currently knows *when*, which is not yet enough to advise anyone about *where*.
///
/// The wording is deliberately flat. It names the next marker and the time until it, and stops there
/// — "Maghrib · 6:02 PM", never "Asr ends at 6:02 PM". Those are not the same claim: the second one
/// asserts a boundary of the prayer's validity, which depends on madhhab and on distinctions Rahmah's
/// timetable does not currently encode. Saying only what the data says is the honest option while the
/// app has no religious reasoning behind it.
struct PrayerIntelligenceView: View {
    @Environment(AppModel.self) private var model

    /// The timetable's own zone, not the location service's. Prayer times are already computed for a
    /// place, and the timetable records which one, so formatting them needs nothing from
    /// `LocationService` or `effectiveLocation` — neither of which this milestone may touch. It also
    /// happens to be the more correct source: the timetable on screen and the zone it is rendered in
    /// can never disagree, because they arrive together.
    private var displayTimeZone: TimeZone {
        TimeZone(identifier: model.prayerTimes.todayTimetable.timeZoneIdentifier) ?? .current
    }

    var body: some View {
        ScrollView {
            // The same minute-level cadence Today uses. A prayer boundary is a minute-scale event,
            // so a faster timer would cost battery to display nothing new.
            TimelineView(.everyMinute) { context in
                let summary = PrayerAssistantSummary(
                    snapshot: model.prayerTimes.snapshot(at: context.date)
                )
                content(for: summary)
            }
            .padding(Spacing.screenMargin)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Prayer Assistant")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.prayerTimes.refresh() }
    }

    @ViewBuilder
    private func content(for summary: PrayerAssistantSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            if let current = summary.current {
                VStack(alignment: .leading, spacing: 2) {
                    Text(current.prayer.displayNameKey(on: current.time))
                        .font(NiyyahFont.heroTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text(timeText(current.time))
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Next")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
                Text("\(Text(summary.next.prayer.displayNameKey(on: summary.next.time))) · \(timeText(summary.next.time))")
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                if summary.nextIsTomorrow {
                    Text("Tomorrow")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
            }

            Text("\(PrayerTimeFormatter.unitCountdown(summary.timeUntilNext)) until \(Text(summary.next.prayer.displayNameKey(on: summary.next.time)))")
                .font(NiyyahFont.body)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Prayer Intelligence is under development. Times come from Rahmah's own prayer engine — the same ones shown on Today.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func timeText(_ date: Date) -> String {
        PrayerTimeFormatter.time(date, timeZone: displayTimeZone, locale: model.settings.locale)
    }
}

#Preview {
    NavigationStack { PrayerIntelligenceView() }
        .environment(AppModel.preview)
}
