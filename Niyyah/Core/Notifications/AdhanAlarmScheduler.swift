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
                // The same bundled clip the notification uses, resolved through `AthanAudio` so the
                // Fajr recitation and the nothing-is-bundled case are handled in one place. No
                // sound means no alarm: an alarm ringing with the default chime would only be a
                // louder version of the wrong thing.
                guard
                    let sound = AthanAudio.notificationSoundFilename(for: item.prayer, voice: voice)
                else { continue }
                do {
                    _ = try await AlarmManager.shared.schedule(
                        id: item.id,
                        configuration: Self.configuration(for: item, soundName: sound)
                    )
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

    /// What the system shows and plays when the alarm fires.
    ///
    /// Only the `alert` presentation is supplied — no countdown, no paused state. That is deliberate
    /// beyond taste: Apple's guide warns that *"AlarmKit expects a widget extension if an app
    /// supports a countdown presentation"* and that without one the system *"may unexpectedly
    /// dismiss alarms and fail to alert"*. A prayer time is an instant rather than a countdown, so
    /// the presentation Rahmah needs is also the one carrying no such obligation.
    ///
    /// **On the sound.** This hands `AlertSound.named` the 18.2-second notification clip, not the
    /// full recitation, because the full take is an mp3 and the system sound facility does not read
    /// mp3. Apple documents no length limit for `AlertSound.named(_:)` — unlike `UNNotificationSound`,
    /// which states *"less than 30 seconds"* outright — but neither does it promise the absence of
    /// one. So the claim this build makes is the modest one: the clip is heard through an alert that
    /// holds, rather than being cut off when a banner retracts.
    ///
    /// **The standing requirement is in full and once.** `AGENTS.md`, Athan playback: the recitation
    /// reaches its own ending, is not looped, and does so whatever state the phone is in. An alarm
    /// holds until someone taps Stop, and a Clock alarm loops its sound while it holds. If AlarmKit
    /// does the same, this configuration repeats the opening of the adhan at the person being called
    /// to pray — a worse failure than the seven-second cut it replaces, because what repeats is
    /// scripture broken mid-phrase. The fix is not a shorter clip and not a different presentation;
    /// it is to hand this the complete recitation, so that any loop point falls after the adhan has
    /// finished. The conversion is not the hard part — ffmpeg writes the whole 2:48 take as a 1.9 MB
    /// IMA4 CAF, verified. What gates it is `docs/ATHAN-AUDIO-AUDIT.md` §4, the unresolved question
    /// of who owns this recording: an 18-second excerpt of it is a small exposure and the complete
    /// work is not. Section 9 of the same document holds the two device answers also needed —
    /// whether a file longer than thirty seconds is accepted here, and whether the sound loops.
    @available(iOS 26.0, *)
    private static func configuration(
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
