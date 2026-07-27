import SwiftUI
import SwiftData

/// The five prayers as one compact band (design option 1b), replacing the full-height list.
///
/// The next prayer's column sits on a white card and turns navy; past prayers mute; a status dot
/// shows logged / upcoming / next. Tapping a column opens that prayer's detail sheet, which is where
/// logging now happens — 1b has no per-row log control, so the detail sheet is the only path. That's
/// the trade the layout makes for fitting the whole day above the fold.
struct PrayerBand: View {
    let timetable: PrayerTimetable
    let timeZone: TimeZone
    let locale: Locale
    let nextPrayer: Prayer
    let now: Date
    let onSelect: (Prayer) -> Void

    @Query private var logs: [PrayerLog]

    init(
        timetable: PrayerTimetable,
        timeZone: TimeZone,
        locale: Locale,
        nextPrayer: Prayer,
        now: Date,
        onSelect: @escaping (Prayer) -> Void
    ) {
        self.timetable = timetable
        self.timeZone = timeZone
        self.locale = locale
        self.nextPrayer = nextPrayer
        self.now = now
        self.onSelect = onSelect

        let key = DayKey.string(for: timetable.day, timeZone: timeZone)
        _logs = Query(filter: #Predicate<PrayerLog> { $0.dayKey == key }, sort: \.prayerDate)
    }

    private var loggedPrayers: Set<Prayer> {
        Set(logs.map(\.prayer))
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Prayer.salah) { prayer in
                column(for: prayer)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func column(for prayer: Prayer) -> some View {
        let time = timetable.time(for: prayer)
        let isNext = prayer == nextPrayer
        let isPast = time <= now && !isNext
        let isLogged = loggedPrayers.contains(prayer)

        return Button {
            onSelect(prayer)
        } label: {
            VStack(spacing: 6) {
                Text(prayer.displayNameKey(on: time))
                    .font(.system(size: 13))
                    .foregroundStyle(columnTint(isNext: isNext, isPast: isPast, emphasis: false))
                Text(PrayerTimeFormatter.time(time, timeZone: timeZone, locale: locale))
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    .foregroundStyle(columnTint(isNext: isNext, isPast: isPast, emphasis: true))
                statusDot(isLogged: isLogged, isNext: isNext)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background {
                if isNext {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(NiyyahColor.surface)
                        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(prayer.englishName), \(PrayerTimeFormatter.time(time, timeZone: timeZone, locale: locale))"))
        .accessibilityValue(Text(isLogged ? "Logged" : (isNext ? "Next prayer" : "Not logged")))
    }

    private func columnTint(isNext: Bool, isPast: Bool, emphasis: Bool) -> Color {
        if isNext { return NiyyahColor.accent }
        if isPast { return NiyyahColor.textTertiary }
        return emphasis ? NiyyahColor.textPrimary : NiyyahColor.textSecondary
    }

    @ViewBuilder
    private func statusDot(isLogged: Bool, isNext: Bool) -> some View {
        if isLogged {
            Circle()
                .fill(NiyyahColor.emerald)
                .frame(width: 8, height: 8)
        } else {
            Circle()
                .strokeBorder(isNext ? NiyyahColor.accent : NiyyahColor.textTertiary.opacity(0.6), lineWidth: 2)
                .frame(width: 8, height: 8)
        }
    }
}
