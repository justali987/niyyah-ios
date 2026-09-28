import WidgetKit
import SwiftUI

/// Minimal palette for the widget process. The app's full design system lives in the app target;
/// widgets keep to system colours plus the two brand accents so they read correctly in every widget
/// rendering mode (including tinted/accented Home Screen and monochrome Lock Screen).
enum WidgetPalette {
    static let accent = Color(red: 0.22, green: 0.42, blue: 0.68)
    static let emerald = Color(red: 0.18, green: 0.55, blue: 0.42)
}

struct PrayerItem: Identifiable, Sendable {
    let prayer: Prayer
    let time: Date
    var id: String { prayer.rawValue }
}

/// What the widget shows in place of (or alongside) the plain countdown — see `WidgetContent.current`
/// for when each case applies. Only the wider families (currently `.systemMedium`) have room to
/// actually render the alternate content; the rest always show the countdown regardless.
enum WidgetContent: Sendable {
    case countdown
    case dhikr(Dhikr)
    case hadith(HadithReference)

    /// Contextual content for `date` given `today`'s timetable — the companion feature this app
    /// offers that a plain countdown doesn't: a hastening-to-prayer hadith as a salah nears, morning
    /// adhkar in the Fajr-to-sunrise window, evening adhkar from Asr to Maghrib. Falls back to the
    /// countdown outside those windows, or whenever the user has turned this off.
    static func current(date: Date, today: PrayerTimetable, next: PrayerMoment, enabled: Bool) -> WidgetContent {
        guard enabled else { return .countdown }

        if next.prayer.isSalah, next.time.timeIntervalSince(date) <= 30 * 60 {
            return .hadith(HadithLibrary.prayerApproaching(for: date))
        }
        if date >= today.fajr, date < today.sunrise {
            return .dhikr(AdhkarLibrary.current(in: .morning, for: date))
        }
        if date >= today.asr, date < today.maghrib {
            return .dhikr(AdhkarLibrary.current(in: .evening, for: date))
        }
        return .countdown
    }
}

/// One rendered moment for the widgets. Not persisted, so it can hold rich value types directly.
struct PrayerEntry: TimelineEntry {
    let date: Date
    let placeName: String
    let timeZone: TimeZone
    let next: PrayerMoment
    let ordered: [PrayerItem]
    let qiblaBearing: Double
    let content: WidgetContent

    /// A believable placeholder for the gallery / redacted states (Dubai).
    static var sample: PrayerEntry {
        let engine = NiyyahEngine()
        let context = SharedPrayerContext(location: .placeholder)
        let now = Date(timeIntervalSince1970: 1_770_000_000)
        let today = engine.timetable(for: now, context: context)
        let next = engine.snapshot(now: now, context: context).next
        return PrayerEntry(
            date: now,
            placeName: context.location.placeName,
            timeZone: context.location.timeZone,
            next: next,
            ordered: today.ordered.map { PrayerItem(prayer: $0.prayer, time: $0.time) },
            qiblaBearing: QiblaCalculator.bearing(from: context.location.coordinates),
            content: .current(date: now, today: today, next: next, enabled: context.adhkarWidgetEnabled)
        )
    }
}

/// Reads the shared context and produces entries at each upcoming prayer boundary so the widgets flip
/// "next prayer" at the right moments. The live countdown itself uses `Text(_, style: .timer)`, which
/// WidgetKit updates without extra entries.
struct PrayerProvider: TimelineProvider {
    private let engine = NiyyahEngine()

    func placeholder(in context: Context) -> PrayerEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        let shared = SharedStore().contextOrDefault()

        // The next several prayer boundaries (≈ a day) so "next prayer" updates without waking too
        // often, PLUS — when the contextual widget content is on — the moments its content actually
        // changes: 30 minutes before each of those prayers (hadith kicks in), and today's
        // fajr/sunrise/asr/maghrib (the morning/evening adhkar windows open and close). Without these,
        // the widget would keep showing stale content between the coarser prayer-to-prayer refreshes.
        var dates: [Date] = [now]
        var cursor = now
        for _ in 0..<8 {
            let next = engine.nextPrayer(now: cursor, context: shared).time
            dates.append(next)
            if shared.adhkarWidgetEnabled {
                dates.append(next.addingTimeInterval(-30 * 60))
            }
            cursor = next.addingTimeInterval(60)
        }
        if shared.adhkarWidgetEnabled {
            let today = engine.timetable(for: now, context: shared)
            dates.append(contentsOf: [today.fajr, today.sunrise, today.asr, today.maghrib])
        }

        // A safety net of routine entries every half hour for the next day, on top of the boundaries
        // above.
        //
        // Boundary-only timelines have no way to recover: between Fajr and Dhuhr there is a gap of
        // several hours with nothing scheduled, so if one entry is missed, wrong, or built from a
        // context that has since changed, the widget shows that stale state for the whole gap. A
        // user reported exactly this — a Lock Screen widget still naming Fajr as the next prayer
        // five hours after Fajr had passed, its countdown ticking upward instead of down.
        //
        // These entries cost nothing at runtime (WidgetKit renders from the timeline without waking
        // the extension) and they bound the error: whatever goes wrong, the widget is correct again
        // within thirty minutes rather than at the next prayer.
        for halfHour in 1...48 {
            dates.append(now.addingTimeInterval(Double(halfHour) * 30 * 60))
        }

        let entries = dates
            .filter { $0 >= now }
            .sorted()
            // Boundary dates and half-hour dates can land on the same instant; duplicate entries at
            // one date are wasted work and make the timeline harder to reason about.
            .reduce(into: [Date]()) { unique, date in
                if unique.last != date { unique.append(date) }
            }
            .map { makeEntry(at: $0, shared: shared) }
        completion(Timeline(entries: entries.isEmpty ? [makeEntry(at: now, shared: shared)] : entries, policy: .atEnd))
    }

    private func makeEntry(at date: Date, shared: SharedPrayerContext? = nil) -> PrayerEntry {
        let context = shared ?? SharedStore().contextOrDefault()
        let snapshot = engine.snapshot(now: date, context: context)
        let today = engine.timetable(for: date, context: context)
        return PrayerEntry(
            date: date,
            placeName: context.location.placeName,
            timeZone: context.location.timeZone,
            next: snapshot.next,
            ordered: today.ordered.map { PrayerItem(prayer: $0.prayer, time: $0.time) },
            qiblaBearing: QiblaCalculator.bearing(from: context.location.coordinates),
            content: .current(date: date, today: today, next: snapshot.next, enabled: context.adhkarWidgetEnabled)
        )
    }
}

/// Shared widget-side helpers.
extension PrayerEntry {
    func timeString(_ date: Date) -> String {
        PrayerTimeFormatter.time(date, timeZone: timeZone)
    }
}

extension Prayer {
    /// Widget-side localized name (the app has its own richer version).
    var widgetName: String { englishName }
}
