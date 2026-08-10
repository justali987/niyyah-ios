import SwiftUI

/// A discreet card that appears only in the quiet window before the next prayer. It offers a gentle
/// preparation nudge (make wudu, leave for the mosque, pause) and a one-tap route into Prayer Focus.
/// Never nags: it simply isn't there outside the window, and it never mentions missed prayers.
struct PrepareCard: View {
    let snapshotAt: (Date) -> TimelineSnapshot
    let timeZone: TimeZone
    /// Minutes before the prayer at which the card starts showing.
    var windowMinutes: Int = defaultWindowMinutes
    var onStartFocus: () -> Void

    static let defaultWindowMinutes = 30

    /// The single source of truth for "is Prepare on screen right now". Today asks this so
    /// `RemembranceCard` can take the slot the moment Prepare falls silent, without the two ever
    /// disagreeing about the window and leaving the screen empty — or briefly showing both.
    static func isShowing(
        _ snapshot: TimelineSnapshot,
        windowMinutes: Int = defaultWindowMinutes
    ) -> Bool {
        let remaining = snapshot.timeUntilNext
        return remaining <= Double(windowMinutes) * 60 && remaining > 0 && snapshot.next.prayer.isSalah
    }

    var body: some View {
        // A coarse 15s tick is plenty for a "minutes before" card.
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let snapshot = snapshotAt(context.date)
            if Self.isShowing(snapshot, windowMinutes: windowMinutes) {
                card(for: snapshot, remaining: snapshot.timeUntilNext)
                    .transition(.opacity)
            }
        }
    }

    /// Styled to the 1b handoff spec, where this is the only card on the Today screen — hence the
    /// exact sizes rather than the generic `NiyyahCard` treatment it used when it was competing with
    /// a countdown card for attention.
    @ViewBuilder
    private func card(for snapshot: TimelineSnapshot, remaining: TimeInterval) -> some View {
        let prayer = snapshot.next.prayer
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(NiyyahColor.emeraldSoft).frame(width: 32, height: 32)
                    Image(systemName: "sparkles")
                        .font(.system(size: 15))
                        .foregroundStyle(NiyyahColor.emerald)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Prepare for \(Text(prayer.displayNameKey))")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text(suggestion(for: prayer))
                        .font(.system(size: 14))
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: Spacing.xs)

                Text(PrayerTimeFormatter.countdown(remaining))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NiyyahColor.emerald)
            }

            Button(action: onStartFocus) {
                HStack(spacing: 9) {
                    Image(systemName: "moon")
                        .font(.system(size: 18))
                    Text("Begin a quiet moment")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(NiyyahColor.emerald)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(NiyyahColor.emeraldSoft, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NiyyahColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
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
