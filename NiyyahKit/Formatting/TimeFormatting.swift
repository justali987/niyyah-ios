import Foundation

/// Shared, locale-aware formatting for prayer times and countdowns. Centralised so the app, the
/// widgets and the notifications all read the same way (and so 12/24-hour choice is one switch).
public enum PrayerTimeFormatter {

    /// A prayer time rendered in the *location's* time zone (correct while travelling) and the given
    /// locale's 12/24-hour convention, unless `use24Hour` overrides it.
    public static func time(
        _ date: Date,
        timeZone: TimeZone,
        locale: Locale = .current,
        use24Hour: Bool? = nil
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        if let use24Hour {
            formatter.dateFormat = use24Hour ? "HH:mm" : "h:mm a"
        } else {
            formatter.timeStyle = .short
            formatter.dateStyle = .none
        }
        return formatter.string(from: date)
    }

    /// "1h 23m" style countdown for a positive interval. Clamps negatives to zero.
    public static func countdown(_ interval: TimeInterval) -> String {
        let clamped = max(0, interval)
        let totalMinutes = Int(clamped / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    /// "01:23:45" precise countdown, seconds included. Only for the Prayer Focus session timer, where
    /// a ticking clock is the point. **Not** for the Today hero — see `unitCountdown`.
    public static func preciseCountdown(_ interval: TimeInterval) -> String {
        let clamped = Int(max(0, interval))
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// A countdown that always carries its units — "1 h 04 m", "04 m", or "less than a minute".
    ///
    /// Never colon-separated, deliberately. The Today hero previously rendered `preciseCountdown`
    /// directly above the prayer's wall-clock time, so the screen showed two colon-separated numbers
    /// stacked ("1:04:32" over "at 8:33 PM") where one was a duration and one a time of day — genuinely
    /// ambiguous at a glance. Unit letters remove the ambiguity without needing a label.
    public static func unitCountdown(_ interval: TimeInterval) -> String {
        let totalMinutes = Int(max(0, interval) / 60)
        if totalMinutes < 1 {
            return String(localized: "less than a minute")
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 {
            return String(format: "%d h %02d m", hours, minutes)
        }
        return String(format: "%d m", minutes)
    }
}
