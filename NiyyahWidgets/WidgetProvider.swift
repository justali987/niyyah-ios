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

/// One rendered moment for the widgets. Not persisted, so it can hold rich value types directly.
struct PrayerEntry: TimelineEntry {
    let date: Date
    let placeName: String
    let timeZone: TimeZone
    let next: PrayerMoment
    let ordered: [PrayerItem]
    let qiblaBearing: Double

    /// A believable placeholder for the gallery / redacted states (Dubai).
    static var sample: PrayerEntry {
        let engine = NiyyahEngine()
        let context = SharedPrayerContext(location: .placeholder)
        let now = Date(timeIntervalSince1970: 1_770_000_000)
        let today = engine.timetable(for: now, context: context)
        return PrayerEntry(
            date: now,
            placeName: context.location.placeName,
            timeZone: context.location.timeZone,
            next: engine.snapshot(now: now, context: context).next,
            ordered: today.ordered.map { PrayerItem(prayer: $0.prayer, time: $0.time) },
            qiblaBearing: QiblaCalculator.bearing(from: context.location.coordinates)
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

        // The next several boundaries (≈ a day) so "next prayer" updates without waking too often.
        var dates: [Date] = [now]
        var cursor = now
        for _ in 0..<8 {
            let next = engine.nextPrayer(now: cursor, context: shared).time
            dates.append(next)
            cursor = next.addingTimeInterval(60)
        }

        let entries = dates.map { makeEntry(at: $0, shared: shared) }
        completion(Timeline(entries: entries, policy: .atEnd))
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
            qiblaBearing: QiblaCalculator.bearing(from: context.location.coordinates)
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
