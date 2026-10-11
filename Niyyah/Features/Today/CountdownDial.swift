import SwiftUI

/// The Today hero from design option 1b: the brand's eight-point star as a countdown dial.
///
/// Replaces the old gradient countdown card. Two defects from the handoff are fixed here: the
/// countdown carries unit letters instead of reading as a wall clock (`1 h 04 m`, never `1:04:32`
/// stacked above `at 8:33 PM`), and it ticks once a minute rather than once a second — a per-second
/// counter creates urgency, which is the opposite of what this app is for.
struct CountdownDial: View {
    let snapshotAt: (Date) -> TimelineSnapshot
    let timeZone: TimeZone
    let locale: Locale

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Handoff geometry.
    private let stageHeight: CGFloat = 290
    private let starSize: CGFloat = 238
    private let faceSize: CGFloat = 188

    var body: some View {
        // A minute cadence, per the handoff. `.everyMinute` aligns to the minute boundary, so the
        // displayed value changes when the clock does rather than a second-offset from it.
        TimelineView(.everyMinute) { context in
            dial(for: snapshotAt(context.date))
        }
        .frame(height: stageHeight)
        .frame(maxWidth: .infinity)
    }

    private func dial(for snapshot: TimelineSnapshot) -> some View {
        let next = snapshot.next
        let exact = PrayerTimeFormatter.time(next.time, timeZone: timeZone, locale: locale)
        let countdown = PrayerTimeFormatter.unitCountdown(snapshot.timeUntilNext)

        return ZStack {
            EightPointStarOutline()
                .frame(width: starSize, height: starSize)
                .opacity(0.55)

            Circle()
                .fill(NiyyahColor.surface)
                .frame(width: faceSize, height: faceSize)
                .shadow(color: .black.opacity(0.07), radius: 12, x: 0, y: 2)

            progressDot(progress: snapshot.progress)

            VStack(spacing: 0) {
                // Sunrise is a marker, not one of the five, so it is not announced as a prayer.
                // The marker itself is neither skipped nor recomputed — only the word above it
                // changes, using the engine's own `isSalah`.
                Text(next.prayer.isSalah ? "NEXT PRAYER" : "UPCOMING")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(NiyyahColor.textTertiary)
                Text(next.prayer.displayNameKey(on: next.time))
                    .font(.system(size: 34, weight: .bold))
                    .tracking(-0.7)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .padding(.top, 7)
                Text(countdown)
                    .font(.system(size: 24, weight: .bold).monospacedDigit())
                    .foregroundStyle(NiyyahColor.accent)
                    .padding(.top, 11)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                Text("at \(exact)")
                    .font(.system(size: 13))
                    .foregroundStyle(NiyyahColor.textTertiary)
                    .padding(.top, 6)
            }
            .frame(width: faceSize - 24)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Next prayer \(next.prayer.englishName), \(countdown) from now, at \(exact)"))
    }

    /// The navy dot that marks progress through the current interval.
    ///
    /// The handoff describes it travelling the star's *perimeter*. It rides a circle inscribed to the
    /// star's points instead: on a rounded eight-point star those two paths differ by only a few
    /// points, and a true perimeter walk needs arc-length parameterisation of the compound path for a
    /// difference nobody can see. Noted rather than silently approximated.
    private func progressDot(progress: Double) -> some View {
        let radius = starSize / 2
        let angle = Angle.degrees(progress.clamped01 * 360 - 90)
        return Circle()
            .fill(NiyyahColor.accent)
            .frame(width: 14, height: 14)
            .overlay(
                Circle()
                    .stroke(NiyyahColor.accent.opacity(0.14), lineWidth: 6)
            )
            .offset(
                x: radius * cos(angle.radians),
                y: radius * sin(angle.radians)
            )
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: progress)
    }
}

private extension Double {
    var clamped01: Double { Swift.min(1, Swift.max(0, self)) }
}

#Preview {
    let context = SharedPrayerContext(location: .placeholder, preferences: PrayerPreferences())
    let engine = NiyyahEngine()
    return CountdownDial(
        snapshotAt: { engine.snapshot(now: $0, context: context) },
        timeZone: .init(identifier: "Asia/Dubai")!,
        locale: .current
    )
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
