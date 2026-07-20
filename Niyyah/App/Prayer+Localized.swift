import SwiftUI

/// UI-facing localization for the engine's `Prayer` / `PrayerStatus` values. Kept in the app layer
/// (NiyyahKit stays UI-free). These use `LocalizedStringKey` *literals* so the String Catalog / .strings
/// extractor can find them and translate to Arabic.
extension Prayer {
    var displayNameKey: LocalizedStringKey {
        switch self {
        case .fajr: "Fajr"
        case .sunrise: "Sunrise"
        case .dhuhr: "Dhuhr"
        case .asr: "Asr"
        case .maghrib: "Maghrib"
        case .isha: "Isha"
        }
    }

    /// On Fridays, Dhuhr is presented as Jumuʻah.
    func displayNameKey(on date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> LocalizedStringKey {
        if self == .dhuhr, calendar.component(.weekday, from: date) == 6 { // 6 == Friday
            return "Jumuʻah"
        }
        return displayNameKey
    }
}

extension PrayerStatus {
    var displayNameKey: LocalizedStringKey {
        switch self {
        case .onTime: "On time"
        case .late: "Late"
        }
    }
}
