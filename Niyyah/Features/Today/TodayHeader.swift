import SwiftUI

/// The top of Today: the civil date, the (clearly-labelled, calculated) Hijri date, and a tappable
/// location chip that opens the method/location sheet — satisfying "clearly show the active
/// calculation method and location; tapping opens an explanation and adjustment sheet."
struct TodayHeader: View {
    let location: LocationSnapshot
    let isTravelling: Bool
    let locale: Locale
    let onTapLocation: () -> Void

    private var now: Date { Date() }

    private var gregorianString: String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = location.timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return formatter.string(from: now)
    }

    private var hijri: HijriDate {
        HijriCalendarKit.hijriDate(for: now, timeZone: location.timeZone)
    }

    /// The 1b handoff's "meta row": both dates on one quiet line, and the city as plain navy text with
    /// a navigation glyph — no pill and no surface. The dial below is the only thing on this screen
    /// asking for attention, so the chrome above it gets out of the way.
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(gregorianString) · \(hijri.mediumString)")
                .font(.system(size: 14))
                .foregroundStyle(NiyyahColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityLabel("\(gregorianString), \(hijri.mediumString) AH")

            Spacer(minLength: Spacing.xs)

            Button(action: onTapLocation) {
                HStack(spacing: 5) {
                    Image(systemName: isTravelling ? "airplane" : (location.isManual ? "mappin.circle.fill" : "location.fill"))
                        .font(.system(size: 13))
                    Text(location.placeName)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(NiyyahColor.accent)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Location \(location.placeName). Adjust calculation method and location")
        }
    }
}
