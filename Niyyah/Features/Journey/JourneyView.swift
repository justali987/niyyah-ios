import SwiftUI
import SwiftData

/// Tab 3. Consistency without pressure: a private weekly reflection, gentle pattern observations, a
/// calm 7-day grid (never a streak), and entrances to Ramadan and Travel modes. When tracking is off,
/// the reflection still works — only the pattern analytics hide.
struct JourneyView: View {
    @Environment(AppModel.self) private var model
    @Query(sort: \PrayerLog.prayerDate, order: .reverse) private var logs: [PrayerLog]
    @Query(sort: \ReflectionEntry.createdAt, order: .reverse) private var reflections: [ReflectionEntry]
    @State private var showReflection = false

    private var settings: SettingsStore { model.settings }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = settings.effectiveLocation.timeZone
        return calendar
    }

    private var currentReflection: ReflectionEntry? {
        let key = WeekKey.string(for: Date(), timeZone: settings.effectiveLocation.timeZone)
        return reflections.first { $0.weekKey == key }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Destinations first. These were previously fourth — below the hadith card, the
                    // reflection card and the whole rhythm grid — which put Tasbih, Zakat, Learn and
                    // the prayer-space finder two or three screens down. They're the things people
                    // open this tab to *do*; the reflective content is what they linger on once
                    // they're here, so it reads better underneath.
                    seasonalCards

                    // Moved here from Today: the 1b Today design is a dial, a band and one card, with
                    // no room for a hadith. Journey isn't covered by that design, and this is the tab
                    // for the slower, reflective content anyway.
                    if settings.hadithOfDayEnabled {
                        NiyyahSection(title: "A hadith to reflect on") {
                            // Ticks every minute so the card actually turns over when the hour does.
                            // `HadithLibrary.current` only changes on the hour, so the visible content
                            // is stable within it — the minute cadence just guarantees the switch
                            // happens promptly while the screen is open, rather than being frozen at
                            // whatever time the view first appeared.
                            TimelineView(.everyMinute) { context in
                                HadithCard(hadith: HadithLibrary.current(for: context.date))
                            }
                        }
                    }

                    reflectionCard

                    if settings.trackingEnabled {
                        rhythmSection
                    } else {
                        trackingOffCard
                    }
                }
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.md)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .navigationTitle("Journey")
            .navigationDestination(for: JourneyRoute.self) { route in
                switch route {
                case .ramadan: RamadanView()
                case .travel: TravelView()
                case .reflections: ReflectionHistoryView()
                case .tasbih: TasbihCounterView()
                case .zakat: ZakatCalculatorView()
                case .learn: LearnView()
                case .musalla: MusallaFinderView()
                }
            }
        }
        .sheet(isPresented: $showReflection) {
            WeeklyReflectionView()
        }
    }

    // MARK: - Reflection

    private var reflectionCard: some View {
        NiyyahSection(title: "This week", subtitle: "A private note to yourself") {
            Button {
                showReflection = true
            } label: {
                NiyyahCard {
                    if let reflection = currentReflection, !reflection.note.isEmpty {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text(reflection.note)
                                .font(NiyyahFont.body)
                                .foregroundStyle(NiyyahColor.textPrimary)
                                .lineLimit(4)
                                .multilineTextAlignment(.leading)
                            Text("Tap to edit")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textTertiary)
                        }
                    } else {
                        HStack(spacing: Spacing.sm) {
                            Image(systemName: "square.and.pencil").foregroundStyle(NiyyahColor.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Write a short reflection")
                                    .font(NiyyahFont.cardTitle)
                                    .foregroundStyle(NiyyahColor.textPrimary)
                                Text("How present did you feel this week? No scores, just words.")
                                    .font(NiyyahFont.caption)
                                    .foregroundStyle(NiyyahColor.textSecondary)
                            }
                        }
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Rhythm (patterns + grid)

    private var rhythmSection: some View {
        let records = logs.map { $0.record(calendar: calendar) }
        let summary = JourneyAnalytics.summary(records: records, now: Date(), days: 28, calendar: calendar)
        let insights = JourneyAnalytics.insights(summary: summary)
        let grid = JourneyAnalytics.dayGrid(records: records, now: Date(), days: 7, calendar: calendar)

        return NiyyahSection(title: "Your rhythm", subtitle: "Gentle patterns, never a scoreboard") {
            VStack(spacing: Spacing.sm) {
                ForEach(insights) { insight in
                    InsightRow(insight: insight)
                }
                NiyyahCard {
                    DayGridView(columns: grid, calendar: calendar)
                }
            }
        }
    }

    private var trackingOffCard: some View {
        NiyyahCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Label("Pattern insights are off", systemImage: "eye.slash")
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text("You've turned off prayer logging, so there's nothing to analyse — and that's completely fine. Your reflections still work. You can turn logging back on in Settings.")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
        }
    }

    // MARK: - Destinations
    //
    // Grouped into labelled sections rather than one long undifferentiated stack: as the companion
    // features landed these became eight identical-looking rows, which read as a junk drawer and
    // buried things people actually open. (Quran moved out entirely — it's a top-level tab now.)

    private var seasonalCards: some View {
        VStack(spacing: Spacing.lg) {
            NiyyahSection(title: "Tools") {
                VStack(spacing: Spacing.sm) {
                    // Withheld from 1.0 — see `FeatureFlags.nearbyPrayerSpaces`. The whole row goes
                    // rather than being disabled: there is nothing a reader could do to make the
                    // finder work this version, so a greyed-out row would only raise the question.
                    if FeatureFlags.nearbyPrayerSpaces {
                        NavigationLink(value: JourneyRoute.musalla) {
                            seasonalRow(
                                symbol: "mappin.and.ellipse",
                                title: "Nearby prayer spaces",
                                subtitle: "Mosques and musallas near you",
                                tint: NiyyahColor.emerald
                            )
                        }
                    }
                    NavigationLink(value: JourneyRoute.tasbih) {
                        seasonalRow(
                            symbol: "circle.grid.cross",
                            title: "Tasbih",
                            subtitle: "A quiet dhikr counter",
                            tint: NiyyahColor.accent
                        )
                    }
                    NavigationLink(value: JourneyRoute.zakat) {
                        seasonalRow(
                            symbol: "circle.grid.2x2",
                            title: "Zakat calculator",
                            subtitle: "Work out what's due, on your device",
                            tint: NiyyahColor.brass
                        )
                    }
                }
            }

            NiyyahSection(title: "Seasons") {
                VStack(spacing: Spacing.sm) {
                    NavigationLink(value: JourneyRoute.ramadan) {
                        seasonalRow(
                            symbol: "moon.stars.fill",
                            title: "Ramadan",
                            subtitle: HijriCalendarKit.isRamadan(Date(), timeZone: settings.effectiveLocation.timeZone) ? "Ramadan Mubarak" : "Suhoor, Iftar and daily reflections",
                            tint: NiyyahColor.brass
                        )
                    }
                    NavigationLink(value: JourneyRoute.travel) {
                        seasonalRow(
                            symbol: "airplane",
                            title: "Travel",
                            subtitle: settings.isTravelling ? "Currently: \(settings.effectiveLocation.placeName)" : "Temporary location and offsets",
                            tint: NiyyahColor.accent
                        )
                    }
                }
            }

            NiyyahSection(title: "Learn & look back") {
                VStack(spacing: Spacing.sm) {
                    NavigationLink(value: JourneyRoute.learn) {
                        seasonalRow(
                            symbol: "text.book.closed",
                            title: "Learn",
                            subtitle: "The 99 Names, and the foundations of Islam",
                            tint: NiyyahColor.emerald
                        )
                    }
                    NavigationLink(value: JourneyRoute.reflections) {
                        seasonalRow(
                            symbol: "book.closed",
                            title: "Past reflections",
                            subtitle: "Look back on earlier weeks",
                            tint: NiyyahColor.emerald
                        )
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func seasonalRow(symbol: String, title: LocalizedStringKey, subtitle: LocalizedStringKey, tint: Color) -> some View {
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                ZStack {
                    Circle().fill(tint.opacity(0.14)).frame(width: 40, height: 40)
                    Image(systemName: symbol).foregroundStyle(tint)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(NiyyahFont.cardTitle).foregroundStyle(NiyyahColor.textPrimary)
                    Text(subtitle).font(NiyyahFont.caption).foregroundStyle(NiyyahColor.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(NiyyahColor.textTertiary)
            }
        }
    }
}

enum JourneyRoute: Hashable {
    case ramadan, travel, reflections, tasbih, zakat, learn, musalla
}

/// One gentle insight row; maps the analytics `kind` to warm, localized wording.
private struct InsightRow: View {
    let insight: JourneyInsight

    var body: some View {
        NiyyahCard {
            HStack(alignment: .top, spacing: Spacing.sm) {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
                    .frame(width: 24)
                Text(message)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }

    private var tint: Color {
        switch insight.tone {
        case .positive: NiyyahColor.emerald
        case .gentle: NiyyahColor.warning
        case .neutral: NiyyahColor.accent
        }
    }

    private var symbol: String {
        switch insight.kind {
        case .gentleStart: "leaf"
        case .consistent: "checkmark.seal"
        case .oftenLate: "clock.badge.exclamationmark"
        case .weekendStronger: "calendar"
        case .congregation: "person.3"
        }
    }

    private var message: LocalizedStringKey {
        switch insight.kind {
        case .gentleStart:
            return "A quiet start. Log a few prayers and gentle patterns will appear here — at your own pace."
        case .consistent(let prayer):
            return "You've been steady with \(Text(prayer.displayNameKey)) lately. Beautiful."
        case .oftenLate(let prayer):
            return "\(Text(prayer.displayNameKey)) is often logged a little late. Would an earlier reminder help?"
        case .weekendStronger(let prayer):
            return "You tend to reach \(Text(prayer.displayNameKey)) more easily on weekends."
        case .congregation(let count):
            return "You prayed in congregation \(count) times recently. May it be accepted."
        }
    }
}

/// The calm 7-day grid: five dots per day (one per salah), filled when logged. No connecting lines,
/// no streak counter — just a soft picture of the week.
private struct DayGridView: View {
    let columns: [DayColumn]
    let calendar: Calendar

    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.xs) {
            ForEach(columns) { column in
                VStack(spacing: 5) {
                    ForEach(Prayer.salah) { prayer in
                        Circle()
                            .fill(column.logged.contains(prayer) ? NiyyahColor.emerald : NiyyahColor.surfaceElevated)
                            .frame(width: 9, height: 9)
                    }
                    Text(weekdayInitial(column.date))
                        .font(.system(size: 10))
                        .foregroundStyle(NiyyahColor.textTertiary)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your last seven days of prayers")
    }

    private func weekdayInitial(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "EEEEE" // narrow weekday
        return formatter.string(from: date)
    }
}

#Preview {
    JourneyView()
        .environment(AppModel.preview)
        .modelContainer(for: [PrayerLog.self, ReflectionEntry.self], inMemory: true)
}
