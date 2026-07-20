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

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(gregorianString)
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text("\(hijri.mediumString) AH")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
            .accessibilityElement(children: .combine)

            Spacer()

            Button(action: onTapLocation) {
                HStack(spacing: Spacing.xxs) {
                    Image(systemName: isTravelling ? "airplane" : (location.isManual ? "mappin.circle.fill" : "location.fill"))
                        .font(.system(size: 12))
                    Text(location.placeName)
                        .font(NiyyahFont.caption)
                        .lineLimit(1)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
                .padding(.vertical, Spacing.xs)
                .padding(.horizontal, Spacing.sm)
                .background(NiyyahColor.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(NiyyahColor.hairline, lineWidth: 1))
                .foregroundStyle(NiyyahColor.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Location \(location.placeName). Adjust calculation method and location")
        }
    }
}
