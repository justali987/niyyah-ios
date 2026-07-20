import Foundation

/// A lightweight Hijri (Islamic) date plus month naming and the notable dates Niyyah surfaces.
///
/// IMPORTANT (and shown to users): these come from Apple's Umm al-Qura *calculated* calendar. Local
/// religious authorities announce months by moon sighting, so the day — and especially the start of
/// Ramadan and the Eids — can differ by ±1 day from what a mosque announces. Niyyah always labels
/// this rather than presenting a calculated Hijri date as authoritative.
public struct HijriDate: Equatable, Sendable {
    public let day: Int
    public let month: Int      // 1…12
    public let year: Int

    public var monthName: String { HijriCalendarKit.monthNames[safe: month - 1] ?? "" }

    /// e.g. "12 Ramadan 1447".
    public var mediumString: String { "\(day) \(monthName) \(year)" }
}

/// A notable Islamic date with a display label and the Gregorian instant it falls on (per the
/// calculated calendar).
public struct IslamicEvent: Equatable, Sendable, Identifiable {
    public enum Kind: String, Sendable {
        case islamicNewYear, ashura, mawlid, ramadanStart, laylatAlQadrNights
        case eidAlFitr, arafah, eidAlAdha

        public var title: String {
            switch self {
            case .islamicNewYear: "Islamic New Year"
            case .ashura: "Day of Ashura"
            case .mawlid: "Mawlid an-Nabi"
            case .ramadanStart: "First day of Ramadan"
            case .laylatAlQadrNights: "Last ten nights of Ramadan"
            case .eidAlFitr: "Eid al-Fitr"
            case .arafah: "Day of Arafah"
            case .eidAlAdha: "Eid al-Adha"
            }
        }
    }

    public let kind: Kind
    public let date: Date // start of the Gregorian day it falls on (calculated)

    public var id: String { "\(kind.rawValue):\(date.timeIntervalSince1970)" }
    public var title: String { kind.title }
}

public enum HijriCalendarKit {

    public static let monthNames = [
        "Muharram", "Safar", "Rabiʻ al-Awwal", "Rabiʻ al-Thani",
        "Jumada al-Awwal", "Jumada al-Thani", "Rajab", "Shaʻban",
        "Ramadan", "Shawwal", "Dhu al-Qiʻdah", "Dhu al-Hijjah"
    ]

    /// Umm al-Qura is the civil calendar of Saudi Arabia and is the closest calculated match to UAE
    /// practice — the app's primary market. Users can switch conventions in Settings if needed.
    public static func calendar(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone
        return calendar
    }

    public static func hijriDate(for date: Date, timeZone: TimeZone = .current) -> HijriDate {
        let c = calendar(timeZone: timeZone).dateComponents([.day, .month, .year], from: date)
        return HijriDate(day: c.day ?? 1, month: c.month ?? 1, year: c.year ?? 1400)
    }

    public static func isRamadan(_ date: Date, timeZone: TimeZone = .current) -> Bool {
        hijriDate(for: date, timeZone: timeZone).month == 9
    }

    /// Upcoming notable dates within roughly the next `days` days, sorted soonest-first. Computed by
    /// projecting each event's fixed Hijri (month, day) into the current and next Hijri year and
    /// converting back to Gregorian — no day-by-day scanning.
    public static func upcomingEvents(
        from now: Date,
        withinDays days: Int = 210,
        timeZone: TimeZone = .current
    ) -> [IslamicEvent] {
        let cal = calendar(timeZone: timeZone)
        let horizon = now.addingTimeInterval(Double(days) * 86_400)

        // (month, day) anchors for each event on the Umm al-Qura calendar.
        let anchors: [(IslamicEvent.Kind, Int, Int)] = [
            (.islamicNewYear, 1, 1),
            (.ashura, 1, 10),
            (.mawlid, 3, 12),
            (.ramadanStart, 9, 1),
            (.laylatAlQadrNights, 9, 21),
            (.eidAlFitr, 10, 1),
            (.arafah, 12, 9),
            (.eidAlAdha, 12, 10)
        ]

        let currentYear = cal.component(.year, from: now)
        var events: [IslamicEvent] = []
        for (kind, month, day) in anchors {
            for year in [currentYear, currentYear + 1] {
                var comps = DateComponents()
                comps.year = year
                comps.month = month
                comps.day = day
                guard let date = cal.date(from: comps) else { continue }
                let startOfDay = cal.startOfDay(for: date)
                if startOfDay >= cal.startOfDay(for: now) && startOfDay <= horizon {
                    events.append(IslamicEvent(kind: kind, date: startOfDay))
                }
            }
        }
        return events.sorted { $0.date < $1.date }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
