import Foundation

#if canImport(AlarmKit)
import ActivityKit
import AlarmKit
import SwiftUI
#endif

/// Whether this device will let Rahmah raise a prayer-time alarm.
///
/// `unsupported` is its own case rather than being folded into `denied`, because the two need
/// opposite things said about them: `denied` is recoverable in Settings, `unsupported` means the
/// person's iOS is older than 26 and there is nothing for them to do about it.
enum AdhanAlarmAuthorization: Equatable, Sendable {
    case unsupported
    case notDetermined
    case authorized
    case denied
}

/// Registers prayer-time alarms with `AlarmKit`, and the only file in the app that imports it.
///
/// **Why an alarm and not a longer notification sound.** Reported from a device: the adhan is heard
/// for about seven seconds unless the app is open, while an established adhan app plays it in full.
/// The clip is not the cause — it is 18.2 seconds against Apple's documented *"less than 30
/// seconds"* — the delivery is. iOS stops a notification sound when its banner retracts, which on an
/// unlocked phone happens after a few seconds, and no sound of any length survives that. An alarm is
/// a different facility: Apple's own description is that it *"overrides both a device's focus and
/// silent mode, if necessary"*, the system schedules it so it fires with the app closed, and it
/// alerts until a person stops it.
///
/// **Why this is a separate object from `NotificationScheduler`.** `AlarmKit` arrived in iOS 26 and
/// Rahmah's deployment target is 17.0, so every call into it sits behind `#available`. Keeping that
/// in one small type leaves the rest of the app free of availability branching, and leaves the
/// decision of *what* to schedule in `AdhanAlarmPlanner`, where it is testable on the pre-iOS-26
/// simulators CI actually runs.
///
/// **The `canImport` guard is not belt-and-braces.** `import AlarmKit` fails outright on an SDK that
/// predates it, taking the whole build down rather than disabling one feature. Codemagic builds on
/// `xcode: latest` and GitHub CI on `latest-stable`, and those two can diverge. With the guard, a
/// toolchain without `AlarmKit` compiles this file into a type that reports `unsupported` and does
/// nothing — exactly what it reports on an iPhone running iOS 17.
///
/// **Authorization is never requested from here.** A reschedule runs on every foreground, and a
/// permission sheet that appears because an app came back to life is how people learn to tap Don't
/// Allow. `requestAuthorization()` exists for the toggle in More to call on the person's own tap;
/// `replaceAll` only ever schedules against permission already granted.
@MainActor
final class AdhanAlarmScheduler {

    /// Whether this build, on this OS, can schedule alarms at all.
    ///
    /// `nonisolated` because a `static` on a `@MainActor` class is main-actor isolated by
    /// default, and this is read from an ordinary computed property on a SwiftUI `View`, which
    /// is not. It reads nothing but the compiled-against SDK and the running OS version.
    nonisolated static var isSupported: Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) { return true }
        return false
        #else
        return false
        #endif
    }

    /// The current permission state, without prompting.
    var authorization: AdhanAlarmAuthorization {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            switch AlarmManager.shared.authorizationState {
            case .authorized: return .authorized
            case .denied: return .denied
            case .notDetermined: return .notDetermined
            @unknown default: return .notDetermined
            }
        }
        #endif
        return .unsupported
    }

    /// Asks for permission, prompting if it has not been asked before.
    ///
    /// Call this from a control the person just touched, never from a lifecycle hook. Without
    /// `NSAlarmKitUsageDescription` in the Info.plist it cannot succeed — Apple's guide states that
    /// if the key is missing or empty, *"apps can't schedule alarms with AlarmKit"* — so the key is
    /// set in `project.yml` alongside the location string.
    func requestAuthorization() async -> AdhanAlarmAuthorization {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            guard let state = try? await AlarmManager.shared.requestAuthorization() else {
                // A thrown error is not a denial. Reporting the state still readable here keeps a
                // transient failure from being recorded as the person having said no.
                return authorization
            }
            switch state {
            case .authorized: return .authorized
            case .denied: return .denied
            case .notDetermined: return .notDetermined
            @unknown default: return .notDetermined
            }
        }
        #endif
        return .unsupported
    }

    /// Replaces every alarm this app has scheduled with the given plan.
    ///
    /// Returns the `key`s the system **actually accepted**, which is what `NotificationScheduler`
    /// silences the matching at-time notifications for. Returning the accepted set rather than the
    /// requested one is the whole safety property: if authorization is missing, the sound file is
    /// absent, or a `schedule` call throws, the set comes back smaller or empty and those prayers
    /// keep their ordinary notification sound. A failure here can leave the adhan no worse than it
    /// is today; it cannot leave a prayer time silent.
    @discardableResult
    func replaceAll(with planned: [PlannedAdhanAlarm], voice: AthanVoice) async -> Set<String> {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            cancelScheduledAlarms()
            guard !planned.isEmpty, authorization == .authorized else { return [] }

            var accepted: Set<String> = []
            for item in planned {
                // The full recitation, not the notification clip. `AthanAudio.alarmSoundFilename`
                // has no fallback to the clip on purpose — see the reasoning there. No sound means
                // no alarm, and this prayer keeps its ordinary notification: an alarm ringing with
                // the default chime would only be a louder version of the wrong thing, and one
                // looping an 18-second fragment would be worse than either.
                guard
                    let sound = AthanAudio.alarmSoundFilename(for: item.prayer, voice: voice)
                else { continue }
                do {
                    // The configuration is built and handed over inside `Self.schedule`, off the
                    // main actor. See there for why it cannot happen here.
                    try await Self.schedule(item, soundName: sound)
                    accepted.insert(item.key)
                } catch {
                    // Per-alarm, so one rejected prayer does not cost the rest of the day.
                    continue
                }
            }
            return accepted
        }
        #endif
        return []
    }

    /// Cancels everything, for when prayer alerts are switched off entirely.
    func cancelAll() {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) { cancelScheduledAlarms() }
        #endif
    }

    #if canImport(AlarmKit)

    /// Every alarm `AlarmKit` holds for this app is one of ours, so clearing the lot is safe and
    /// makes a reschedule idempotent in the same way `removeAllPendingNotificationRequests` does
    /// for notifications.
    @available(iOS 26.0, *)
    private func cancelScheduledAlarms() {
        guard let existing = try? AlarmManager.shared.alarms else { return }
        for alarm in existing {
            try? AlarmManager.shared.cancel(id: alarm.id)
        }
    }

    /// Builds the configuration and hands it to `AlarmKit`, both in the same nonisolated context.
    ///
    /// **Why this is a function of its own, and why it is `nonisolated`.** `AlarmConfiguration` is
    /// not `Sendable`, and this class is `@MainActor`, which makes its statics main-actor isolated
    /// unless they say otherwise. So building the configuration in main-actor code and then passing
    /// it to `AlarmManager.schedule`, which is `nonisolated async`, sends a non-`Sendable` value
    /// across an isolation boundary. Under Swift 6 that is not a warning:
    ///
    /// > sending value of non-Sendable type `AlarmManager.AlarmConfiguration<AdhanAlarmMetadata>`
    /// > risks causing data races
    ///
    /// Build it and consume it on the same side of the boundary and nothing crosses. What does cross
    /// is a `PlannedAdhanAlarm` and a `String`, both `Sendable`. This is the same rule that makes
    /// `isSupported` `nonisolated`, applied to the one place it actually bites.
    @available(iOS 26.0, *)
    nonisolated private static func schedule(
        _ item: PlannedAdhanAlarm,
        soundName: String
    ) async throws {
        _ = try await AlarmManager.shared.schedule(
            id: item.id,
            configuration: configuration(for: item, soundName: soundName)
        )
    }

    /// What the system shows and plays when the alarm fires.
    ///
    /// Only the `alert` presentation is supplied — no countdown, no paused state. That is deliberate
    /// beyond taste: Apple's guide warns that *"AlarmKit expects a widget extension if an app
    /// supports a countdown presentation"* and that without one the system *"may unexpectedly
    /// dismiss alarms and fail to alert"*. A prayer time is an instant rather than a countdown, so
    /// the presentation Rahmah needs is also the one carrying no such obligation.
    ///
    /// **On the sound.** This hands `AlertSound.named` the complete recitation — `athan_alarm.caf`,
    /// or `athan_alarm_fajr.caf` at Fajr — and not the 18.2-second notification clip. The
    /// requirement in `AGENTS.md` (Athan playback) is that the athan plays in full, once, whatever
    /// state the phone is in, and the shape of AlarmKit makes those three one decision rather than
    /// three. An alarm holds until a person taps Stop and sounds its audio while it holds, the way a
    /// Clock alarm does. Give it a fragment and the fragment repeats; give it the whole adhan and
    /// any repeat falls after the recitation has already finished, which is the same thing as being
    /// heard once.
    ///
    /// So the length is not a limitation worked around here — it is the mechanism. The remaining
    /// unknown is narrower than it was: Apple documents no length limit for `AlertSound.named(_:)`,
    /// unlike `UNNotificationSound` with its *"less than 30 seconds"*, but documents no absence of
    /// one either. If an undocumented cap does exist, `schedule` throws, `replaceAll` reports the
    /// prayer as not accepted, and it keeps its ordinary notification — the same degradation as a
    /// missing file. `docs/ATHAN-AUDIO-AUDIT.md` section 9 records what to check on a device.
    @available(iOS 26.0, *)
    nonisolated private static func configuration(
        for item: PlannedAdhanAlarm,
        soundName: String
    ) -> AlarmManager.AlarmConfiguration<AdhanAlarmMetadata> {
        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource(String.LocalizationValue(item.prayer.englishName)),
            stopButton: AlarmButton(
                text: LocalizedStringResource("Stop"),
                textColor: .white,
                systemImageName: "checkmark"
            )
        )
        let attributes = AlarmAttributes<AdhanAlarmMetadata>(
            presentation: AlarmPresentation(alert: alert),
            metadata: AdhanAlarmMetadata(prayer: item.prayer.rawValue),
            // The tint is how a person tells one app's alarm from another's on the Lock Screen.
            tintColor: NiyyahColor.accent
        )
        return AlarmManager.AlarmConfiguration<AdhanAlarmMetadata>.alarm(
            schedule: .fixed(item.fireDate),
            attributes: attributes,
            sound: .named(soundName)
        )
    }

    #endif
}

#if canImport(AlarmKit)
/// Carried on the alarm so a later build can tell which prayer is ringing without re-deriving it
/// from the time. `AlarmMetadata` requires `Codable`, `Hashable` and `Sendable`; the raw value is
/// stored rather than `Prayer` itself to keep the stored shape stable if that enum ever gains cases.
@available(iOS 26.0, *)
struct AdhanAlarmMetadata: AlarmMetadata {
    let prayer: String
}
#endif
