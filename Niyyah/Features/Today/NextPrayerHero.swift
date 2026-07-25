import SwiftUI

/// The Today hero: the single most important thing on launch. A live countdown to the next prayer,
/// its exact time, and a slim progress bar showing where "now" sits between the current and next
/// prayer. Driven by `TimelineView(.periodic)` so only this subview redraws each second.
///
/// It takes a `snapshot(at:)` closure rather than the provider directly, so it previews without any
/// services and stays purely presentational.
struct NextPrayerHero: View {
    let snapshotAt: (Date) -> TimelineSnapshot
    let timeZone: TimeZone
    let locale: Locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let snapshot = snapshotAt(context.date)
            hero(for: snapshot)
        }
        .padding(Spacing.lg)
        .background(gradient, in: RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                .strokeBorder(NiyyahColor.hairline, lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            GlowBehind(tint: NiyyahColor.accent, diameter: 190) { QuietMotif() }
                .offset(x: 42, y: -38)
                .clipped()
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottomLeading) {
            Crescent()
                .fill(NiyyahColor.emerald.opacity(0.08))
                .frame(width: 56, height: 56)
                .offset(x: -14, y: 18)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
    }

    /// A soft, diagonal wash — a gentle step up from a flat fill without becoming a loud gradient.
    private var gradient: LinearGradient {
        LinearGradient(
            colors: [NiyyahColor.heroTop, NiyyahColor.heroBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    private func hero(for snapshot: TimelineSnapshot) -> some View {
        let next = snapshot.next
        let nextDate = next.time
        let exact = PrayerTimeFormatter.time(nextDate, timeZone: timeZone, locale: locale)
        let countdown = PrayerTimeFormatter.preciseCountdown(snapshot.timeUntilNext)
        let coarse = PrayerTimeFormatter.countdown(snapshot.timeUntilNext)

        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: next.prayer.symbolName)
                    .foregroundStyle(NiyyahColor.accent)
                Text("Next prayer")
                    .font(NiyyahFont.captionStrong)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.6)
            }

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(next.prayer.displayNameKey(on: nextDate))
                    .font(NiyyahFont.heroTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)

                Text(countdown)
                    .font(NiyyahFont.heroCountdown)
                    .foregroundStyle(NiyyahColor.accent)
                    .contentTransition(reduceMotion ? .identity : .numericText())

                Text("at \(exact)")
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }

            progressBar(for: snapshot)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Next prayer \(next.prayer.englishName), in \(coarse), at \(exact)"))
    }

    @ViewBuilder
    private func progressBar(for snapshot: TimelineSnapshot) -> some View {
        VStack(spacing: Spacing.xs) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(NiyyahColor.hairline)
                    Capsule()
                        .fill(NiyyahColor.accent)
                        .frame(width: max(4, geo.size.width * snapshot.progress))
                }
            }
            .frame(height: 5)

            HStack {
                if let current = snapshot.current {
                    Text(current.prayer.displayNameKey)
                }
                Spacer()
                Text(snapshot.next.prayer.displayNameKey)
            }
            .font(NiyyahFont.caption)
            .foregroundStyle(NiyyahColor.textTertiary)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    let context = SharedPrayerContext(location: .placeholder, preferences: PrayerPreferences())
    let engine = NiyyahEngine()
    return NextPrayerHero(
        snapshotAt: { engine.snapshot(now: $0, context: context) },
        timeZone: .init(identifier: "Asia/Dubai")!,
        locale: .current
    )
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
