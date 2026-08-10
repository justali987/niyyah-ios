import SwiftUI

/// Fills Today's single card slot whenever `PrepareCard` is silent — which, before this existed, was
/// most of the day. Prepare only appears in the 30 minutes before a prayer, so it covered roughly 150
/// minutes out of 1440; the other ~90% of the day Today was a dial, a prayer band, and an empty screen.
/// Widening Prepare's window could never fix that, because the Fajr-to-Dhuhr gap is eight hours long.
///
/// The mapping below is deliberately conservative about fiqh. It does **not** assert when morning or
/// evening adhkar "must" be said — scholars differ on how far those windows extend, and this app has
/// no business ruling on it. It simply shows the remembrance whose own wording suits the part of the
/// day you're in ("we enter the morning", "we enter the evening"), and titles the card after that
/// wording rather than after a time rule.
///
/// The one stretch with no traditional adhkar of its own — Dhuhr to Asr — offers the Tasbih counter
/// instead. That also lifts Tasbih out of the Journey tab, where it was one of the buried options.
struct RemembranceCard: View {
    let timetable: PrayerTimetable
    var onOpenTasbih: () -> Void
    var onReadAll: (DhikrCategory) -> Void

    var body: some View {
        // A minute is plenty: every boundary here is a prayer time, not a countdown.
        TimelineView(.everyMinute) { context in
            let date = context.date
            switch Self.moment(at: date, in: timetable) {
            case .morning:
                NiyyahSection(title: "Morning remembrance") {
                    rotating(.morning, at: date)
                }
            case .quiet:
                NiyyahSection(title: "A quiet moment") {
                    tasbihCard
                }
            case .evening:
                NiyyahSection(title: "Evening remembrance") {
                    rotating(.evening, at: date)
                }
            case .night:
                NiyyahSection(title: "Before sleep") {
                    rotating(.beforeSleep, at: date)
                }
            }
        }
    }

    /// One dhikr from the category — a different one each hour — plus a way into the whole sitting.
    /// The card is a prompt, not the feature: the morning and evening adhkar are said as a set, and
    /// `AdhkarListView` is where that actually happens.
    @ViewBuilder
    private func rotating(_ category: DhikrCategory, at date: Date) -> some View {
        let all = AdhkarLibrary.dhikr(for: category)
        DhikrCard(dhikr: AdhkarLibrary.current(in: category, for: date))

        if all.count > 1 {
            Button { onReadAll(category) } label: {
                HStack(spacing: 5) {
                    Text("Read all \(all.count)")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .font(NiyyahFont.captionStrong)
                .foregroundStyle(NiyyahColor.accent)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Which part of the day

    enum Moment {
        case morning, quiet, evening, night
    }

    /// Covers the full 24 hours with no gaps. The final `night` case deliberately catches both sides
    /// of midnight: after Isha, and the pre-dawn hours before today's Fajr.
    static func moment(at date: Date, in timetable: PrayerTimetable) -> Moment {
        if date >= timetable.fajr, date < timetable.dhuhr { return .morning }
        if date >= timetable.dhuhr, date < timetable.asr { return .quiet }
        if date >= timetable.asr, date < timetable.isha { return .evening }
        return .night
    }

    // MARK: - Pieces

    private var tasbihCard: some View {
        Button(action: onOpenTasbih) {
            NiyyahCard {
                HStack(spacing: Spacing.sm) {
                    ZStack {
                        Circle()
                            .fill(NiyyahColor.emeraldSoft)
                            .frame(width: 32, height: 32)
                        Image(systemName: "circle.grid.cross")
                            .font(.system(size: 14))
                            .foregroundStyle(NiyyahColor.emerald)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Count a tasbih")
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)
                        Text("Subḥān Allāh, Alḥamdu lillāh, Allāhu akbar — in sets of thirty-three.")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: Spacing.xs)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Spacing.lg) {
            RemembranceCard(
                timetable: AppModel.preview.prayerTimes.todayTimetable,
                onOpenTasbih: {},
                onReadAll: { _ in }
            )
        }
        .padding()
    }
    .background(NiyyahColor.canvas)
}
