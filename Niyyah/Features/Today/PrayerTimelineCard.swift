import SwiftUI
import SwiftData

/// The compact daily timeline: Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha. Sunrise is shown as a dim
/// boundary and is never loggable. Each past/current salah gets a true one-tap "I prayed" pill;
/// tapping the row body opens the detail sheet for optional fields or to edit/undo.
///
/// Logged state comes from a live `@Query`, so logging anywhere in the app updates these rows
/// instantly. When tracking is disabled the card is purely times — no logging affordances at all.
struct PrayerTimelineCard: View {
    let timetable: PrayerTimetable
    let timeZone: TimeZone
    let locale: Locale
    let now: Date
    let trackingEnabled: Bool
    let onSelect: (Prayer) -> Void
    let onQuickLog: (Prayer) -> Void

    @Query private var logs: [PrayerLog]

    init(
        timetable: PrayerTimetable,
        timeZone: TimeZone,
        locale: Locale,
        now: Date,
        trackingEnabled: Bool,
        onSelect: @escaping (Prayer) -> Void,
        onQuickLog: @escaping (Prayer) -> Void
    ) {
        self.timetable = timetable
        self.timeZone = timeZone
        self.locale = locale
        self.now = now
        self.trackingEnabled = trackingEnabled
        self.onSelect = onSelect
        self.onQuickLog = onQuickLog

        let key = DayKey.string(for: timetable.day, timeZone: timeZone)
        _logs = Query(filter: #Predicate<PrayerLog> { $0.dayKey == key }, sort: \.prayerDate)
    }

    private var logByPrayer: [Prayer: PrayerLog] {
        logs.reduce(into: [:]) { $0[$1.prayer] = $1 }
    }

    /// Index (in `ordered`) of the marker whose period we're currently in.
    private var currentIndex: Int? {
        let ordered = timetable.ordered
        return ordered.lastIndex { $0.time <= now }
    }

    var body: some View {
        NiyyahCard(padding: Spacing.xs) {
            VStack(spacing: 0) {
                // Only the five obligatory prayers are shown here — Sunrise is a boundary marker, not
                // something to pray, so it's excluded from this list (still used internally via
                // `currentIndex`, computed against the full marker set, to time the "current" highlight).
                // Iterate the `Prayer` enum directly (Identifiable) — Swift can't form key paths into
                // the `(prayer, time)` tuples of `ordered`, so we look time up per prayer instead.
                ForEach(Prayer.salah) { prayer in
                    let index = Prayer.allCases.firstIndex(of: prayer) ?? 0
                    row(prayer: prayer, time: timetable.time(for: prayer), index: index)
                    if prayer != .isha {
                        Divider().overlay(NiyyahColor.hairline).padding(.leading, 48)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func row(prayer: Prayer, time: Date, index: Int) -> some View {
        let state: PrayerRowState = {
            if index == currentIndex { return .current }
            return time <= now ? .past : .upcoming
        }()
        let timeString = PrayerTimeFormatter.time(time, timeZone: timeZone, locale: locale)
        let log = logByPrayer[prayer]
        let isPastOrNow = time <= now

        HStack(spacing: Spacing.sm) {
            Button {
                if prayer.isSalah { onSelect(prayer) }
            } label: {
                rowContent(prayer: prayer, time: time, timeString: timeString, state: state, log: log)
            }
            .buttonStyle(.plain)
            .disabled(!prayer.isSalah)

            trailingControl(prayer: prayer, log: log, isPastOrNow: isPastOrNow)
        }
        .padding(.horizontal, Spacing.xs)
    }

    @ViewBuilder
    private func rowContent(prayer: Prayer, time: Date, timeString: String, state: PrayerRowState, log: PrayerLog?) -> some View {
        HStack(spacing: Spacing.sm) {
            ZStack {
                Circle()
                    .fill(state == .current ? NiyyahColor.accentSoft : NiyyahColor.surfaceElevated)
                    .frame(width: 36, height: 36)
                Image(systemName: prayer.symbolName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(state == .current ? NiyyahColor.accent : (prayer.isSalah ? NiyyahColor.textSecondary : NiyyahColor.textTertiary))
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(prayer.displayNameKey(on: time))
                    .font(NiyyahFont.prayerName)
                    .foregroundStyle(prayer.isSalah ? NiyyahColor.textPrimary : NiyyahColor.textSecondary)
                if let log {
                    Text(log.status.displayNameKey)
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.emerald)
                } else if state == .current {
                    Text("Now")
                        .font(NiyyahFont.captionStrong)
                        .foregroundStyle(NiyyahColor.accent)
                }
            }

            Spacer(minLength: Spacing.xs)

            Text(timeString)
                .font(NiyyahFont.prayerTime)
                .foregroundStyle(prayer.isSalah ? NiyyahColor.textPrimary : NiyyahColor.textSecondary)
        }
        .padding(.vertical, Spacing.sm)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func trailingControl(prayer: Prayer, log: PrayerLog?, isPastOrNow: Bool) -> some View {
        if !trackingEnabled || !prayer.isSalah {
            // Keep alignment stable with an invisible spacer of the pill's width.
            Color.clear.frame(width: 28, height: 1)
        } else if log != nil {
            Button {
                onSelect(prayer)
            } label: {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(NiyyahColor.emerald)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(prayer.englishName) logged. Edit")
        } else if isPastOrNow {
            Button {
                onQuickLog(prayer)
            } label: {
                Image(systemName: "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(NiyyahColor.textTertiary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Log \(prayer.englishName) as prayed")
        } else {
            Color.clear.frame(width: 28, height: 1)
        }
    }
}
