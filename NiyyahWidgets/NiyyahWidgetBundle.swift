import WidgetKit
import SwiftUI

/// The widget extension's entry point. Bundles the widget families Niyyah ships: next prayer
/// (Home + Lock Screen), full timetable, the Qibla shortcut, the hourly ayah, and the Live
/// Activity.
@main
struct NiyyahWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        TimetableWidget()
        QiblaWidget()
        AyahWidget()
        PrayerLiveActivityWidget()
    }
}
