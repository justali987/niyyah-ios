import Foundation
import ActivityKit

/// Starts, refreshes, and ends Niyyah's Live Activity — mirrors `NotificationScheduler`'s shape.
///
/// Local-only, like the rest of the app: there is no push server, so content only refreshes when the
/// app actually runs (launch, foreground, or a settings change that could move the next-prayer target
/// — method, location, manual offset, madhhab). Between refreshes the Lock Screen countdown ticks on
/// its own via `Text(_, style: .timer)`. This means the Activity can only flip from one prayer to the
/// next when the app is opened (or reacts to a foreground event) at or after that prayer's time — if
/// the app is never reopened, the Lock Screen keeps showing the same prayer, stale, until iOS's own
/// Live Activity lifetime limit ends it. This is an inherent limit of a local-only implementation, not
/// a bug — the same honest tradeoff the existing WidgetKit widgets already make with their own
/// opportunistic, OS-throttled timeline reloads.
@MainActor
final class PrayerLiveActivityController {
    private let engine = NiyyahEngine()

    var isSupported: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Updates the running Activity in place if one exists (no flicker), starts one if the feature is
    /// on and none exists yet, or ends any running Activity if the feature is off or unsupported.
    func refresh(context: SharedPrayerContext, enabled: Bool, now: Date = Date()) async {
        guard enabled, isSupported else {
            await endAll()
            return
        }

        let snapshot = engine.snapshot(now: now, context: context)
        let state = PrayerLiveActivityAttributes.ContentState.from(snapshot: snapshot, placeName: context.location.placeName)
        let content = ActivityContent(state: state, staleDate: snapshot.next.time)

        let running = Activity<PrayerLiveActivityAttributes>.activities
        if let existing = running.first {
            await existing.update(content)
            // Keep the invariant "at most one" — extras shouldn't normally occur, but clean up if they do.
            for extra in running.dropFirst() {
                await extra.end(nil, dismissalPolicy: .immediate)
            }
        } else {
            _ = try? Activity<PrayerLiveActivityAttributes>.request(attributes: PrayerLiveActivityAttributes(), content: content)
        }
    }

    func endAll() async {
        for activity in Activity<PrayerLiveActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
