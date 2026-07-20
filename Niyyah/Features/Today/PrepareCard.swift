import SwiftUI

/// A discreet card that appears only in the quiet window before the next prayer. It offers a gentle
/// preparation nudge (make wudu, leave for the mosque, pause) and a one-tap route into Prayer Focus.
/// Never nags: it simply isn't there outside the window, and it never mentions missed prayers.
struct PrepareCard: View {
    let snapshotAt: (Date) -> TimelineSnapshot
    let timeZone: TimeZone
    /// Minutes before the prayer at which the card starts showing.
    var windowMinutes: Int = 30
    var onStartFocus: () -> Void

    var body: some View {
        // A coarse 15s tick is plenty for a "minutes before" card.
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let snapshot = snapshotAt(context.date)
            let remaining = snapshot.timeUntilNext
            if remaining <= Double(windowMinutes) * 60, remaining > 0, snapshot.next.prayer.isSalah {
                card(for: snapshot, remaining: remaining)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private func card(for snapshot: TimelineSnapshot, remaining: TimeInterval) -> some View {
        let prayer = snapshot.next.prayer
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                ZStack {
                    Circle().fill(NiyyahColor.emeraldSoft).frame(width: 40, height: 40)
                    Image(systemName: "sparkles")
                        .foregroundStyle(NiyyahColor.emerald)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Prepare for \(Text(prayer.displayNameKey))")
                        .font(NiyyahFont.cardTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text(suggestion(for: prayer))
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: Spacing.xs)

                Text(PrayerTimeFormatter.countdown(remaining))
                    .font(NiyyahFont.captionStrong)
                    .foregroundStyle(NiyyahColor.emerald)
            }

            Button(action: onStartFocus) {
                Label("Begin a quiet moment", systemImage: "moon.circle")
            }
            .buttonStyle(SecondaryButtonStyle(tint: NiyyahColor.emerald))
            .padding(.top, Spacing.xs)
        }
        .accessibilityElement(children: .combine)
    }

    /// A calm, non-prescriptive suggestion. Kept respectful and optional in tone.
    private func suggestion(for prayer: Prayer) -> LocalizedStringKey {
        switch prayer {
        case .fajr: "A gentle start — make wudu and ease into the day."
        case .dhuhr: "A short pause in the day. Step away when you can."
        case .asr: "A moment to reset before the afternoon runs on."
        case .maghrib: "The day softens. Make wudu and settle in."
        case .isha: "Wind down. A calm close to the day."
        case .sunrise: "A moment of light."
        }
    }
}
