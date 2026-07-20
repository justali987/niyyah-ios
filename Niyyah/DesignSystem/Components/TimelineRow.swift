import SwiftUI

/// Where a marker sits relative to now — drives the row's emphasis and colour.
enum PrayerRowState {
    case past
    case current
    case upcoming
}

/// One row in the daily prayer timeline. Purely presentational (the caller supplies the formatted
/// time and handles taps), so it previews cleanly and stays reusable in the timetable widget's cousin
/// layouts. RTL-safe: it relies on leading/trailing, never left/right.
struct TimelineRow: View {
    let symbolName: String
    let name: LocalizedStringKey
    let time: String
    var detail: LocalizedStringKey?
    var state: PrayerRowState = .upcoming
    var isLogged: Bool = false
    /// Sunrise is shown dimmer and is never "loggable".
    var isBoundary: Bool = false

    private var accentColor: Color {
        switch state {
        case .current: NiyyahColor.accent
        case .past: NiyyahColor.textTertiary
        case .upcoming: NiyyahColor.textSecondary
        }
    }

    var body: some View {
        HStack(spacing: Spacing.sm) {
            ZStack {
                Circle()
                    .fill(state == .current ? NiyyahColor.accentSoft : NiyyahColor.surfaceElevated)
                    .frame(width: 36, height: 36)
                Image(systemName: symbolName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(state == .current ? NiyyahColor.accent : accentColor)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(NiyyahFont.prayerName)
                    .foregroundStyle(isBoundary ? NiyyahColor.textSecondary : NiyyahColor.textPrimary)
                if let detail {
                    Text(detail)
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }

            Spacer(minLength: Spacing.xs)

            if state == .current {
                Text("Now")
                    .font(NiyyahFont.captionStrong)
                    .foregroundStyle(NiyyahColor.accent)
                    .padding(.vertical, 2)
                    .padding(.horizontal, Spacing.xs)
                    .background(NiyyahColor.accentSoft, in: Capsule())
            }

            Text(time)
                .font(NiyyahFont.prayerTime)
                .foregroundStyle(isBoundary ? NiyyahColor.textSecondary : NiyyahColor.textPrimary)

            if isLogged {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(NiyyahColor.emerald)
                    .accessibilityLabel("Logged")
            } else if !isBoundary {
                // Reserve the same trailing width so times stay aligned whether logged or not.
                Image(systemName: "circle")
                    .font(.system(size: 15))
                    .foregroundStyle(NiyyahColor.hairline)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, Spacing.xs)
        .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 0) {
        TimelineRow(symbolName: "sunrise", name: "Fajr", time: "4:52 AM", state: .past, isLogged: true)
        TimelineRow(symbolName: "sun.max", name: "Sunrise", time: "6:09 AM", isBoundary: true)
        TimelineRow(symbolName: "sun.max.fill", name: "Dhuhr", time: "12:28 PM", detail: "Jumuʻah", state: .current)
        TimelineRow(symbolName: "sun.min", name: "Asr", time: "3:47 PM", state: .upcoming)
    }
    .padding()
    .background(NiyyahColor.canvas)
}
