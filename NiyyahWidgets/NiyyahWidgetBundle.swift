import WidgetKit
import SwiftUI

/// The widget extension's entry point. Bundles the three widget families Niyyah ships:
/// next prayer (Home + Lock Screen), full timetable, and the Qibla shortcut.
@main
struct NiyyahWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        TimetableWidget()
        QiblaWidget()
    }
}
