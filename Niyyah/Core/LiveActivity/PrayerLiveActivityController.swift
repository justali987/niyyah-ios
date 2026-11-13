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
///
/// `LiveActivityWindow`, at the foot of this file, decides *whether* there should be one at all at
/// a given instant — a separate question from what it says.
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

        // Outside the window the island is given back. Note the asymmetry this leaves, which is the
        // same local-only limit documented above: starting and ending both require the app to be
        // running, so an Activity begun inside a window is only ended the next time Rahmah runs. The
        // window stops one being created at any hour of the day — it cannot retire one while the app
        // is closed, because without a push server nothing is there to do it.
        guard LiveActivityWindow.contains(snapshot: snapshot, now: now) else {
            await endAll()
            return
        }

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

/// When Rahmah's Live Activity is allowed to exist at all.
///
/// A Live Activity is not a widget you can glance at; it occupies the Dynamic Island for its entire
/// lifetime, and iOS offers no way to show one on the Lock Screen without the island. The controller
/// used to start one whenever the feature was on and end it only when the feature was off, so a
/// countdown to a prayer four hours away sat in the notch all day. Being *able* to show something
/// permanently is not a reason to.
///
/// So the Activity exists in a window either side of a marker: shortly before the next one, and for
/// a while after one has begun. Outside that, the island belongs to whatever the person is actually
/// doing.
///
/// A separate namespace rather than statics on the controller, which is `@MainActor`: this is pure
/// arithmetic the tests should be able to call without touching ActivityKit or the main actor.
///
/// **Sunrise counts as a marker here, deliberately, and this is the one place in the app where it
/// does.** `AthanPlayer` and `NotificationPlanner` both iterate `Prayer.salah`, which excludes it,
/// and both have tests saying so: an athan at sunrise would be a call to a prayer that does not
/// exist. A countdown is the opposite case. Sunrise is when the Fajr window closes, which is the
/// most time-critical fact of that hour, and the island reads "NEXT · Sunrise" rather than
/// anything suggesting a prayer to attend. So the asymmetry is the point rather than an oversight,
/// and it is pinned by a test so the next reader tidying up towards `Prayer.salah` has to argue
/// with it first.
enum LiveActivityWindow {
    /// How long before a marker the Activity may appear.
    static let lead: TimeInterval = 30 * 60

    /// How long after a marker has begun the Activity may remain — long enough to still be useful
    /// to someone who has just heard the athan, and short enough not to become scenery.
    static let trail: TimeInterval = 15 * 60

    static func contains(snapshot: TimelineSnapshot, now: Date) -> Bool {
        let untilNext = snapshot.next.time.timeIntervalSince(now)
        let sinceCurrent = now.timeIntervalSince(snapshot.currentStart)
        return untilNext <= lead || sinceCurrent <= trail
    }
}
