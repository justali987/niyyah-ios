import AVFoundation
import Foundation

/// What the athan should be doing at one instant — decided arithmetically, with no reference to
/// AVFoundation or to what is currently sounding, so the rule can be tested without audio hardware.
///
/// `.sounding(offset:)` is the whole point of this type. The athan is not a track that gets paused
/// and resumed; it is an event happening in the world at a known time. So the question is never
/// "where had we got to?" but "how far into the call to prayer is it right now?" — which means a
/// recitation picked up after the app was closed starts where the muezzin would be, not where the
/// audio happened to stop.
enum AthanPlayback: Equatable, Sendable {
    case silent
    case sounding(prayer: Prayer, offset: TimeInterval)

    /// Hard ceiling on how long after a prayer time the athan may still begin.
    ///
    /// The recitation's own length is the real limit and it is far shorter — about 2m48s, and 3m14s
    /// for Fajr — so this never binds on the recordings shipping today. It exists for the build where
    /// someone drops in a longer file: an athan that strikes up ten minutes after Maghrib is not a
    /// call to prayer any more, it is a wrong alarm, and that must be impossible by construction
    /// rather than by whoever chooses the next recording happening to choose a short one.
    static let latestStart: TimeInterval = 600
}

/// Plays the full call to prayer (adhan) in-app at prayer time.
///
/// **Documented limitation**: iOS local notifications can only carry a custom sound up to ~30 seconds
/// — nowhere near a real adhan's length — so a complete recitation can only play through this
/// `AVAudioPlayer` while Rahmah is actually open. The app deliberately does not declare the `audio`
/// background mode, so leaving the app stops the sound; what it does instead is resume at the right
/// *place* on return (see `AthanPlayback`). The at-time notification (`NotificationScheduler`) still
/// fires with its own 18-second clip regardless.
///
/// Asks `AthanAudio` for the bundled recitation; if none is present, `hasBundledAudio` is `false` and
/// `syncPlayback` is a no-op — the scheduling machinery works standalone, so a licensed file can be
/// dropped in later without any other code changes. More hides its athan controls in that state, so
/// the toggle is never offered for an athan that cannot play.
@MainActor
@Observable
final class AthanPlayer: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private(set) var isPlaying = false

    /// The voice being auditioned from the picker, or `nil`.
    ///
    /// Tracked separately from `isPlaying` for two reasons. The picker needs to know *which* row is
    /// sounding, not merely that something is. And an audition must never be mistaken for the athan:
    /// previewing a recitation at noon must not mark today's Dhuhr as already called, and must not
    /// make the Quran reader think it is athan time.
    private(set) var previewingVoice: AthanVoice?

    /// Which recitation the audition is playing — the ordinary one or Fajr's.
    ///
    /// Only the diagnostics screen ever sets this to anything but `.dhuhr`, and it exists so that a
    /// second tap on the *same* button stops the audition while a tap on the *other* one switches
    /// recitation rather than silently doing nothing. The voice picker is unaffected: one prayer,
    /// one row, same behaviour as before.
    private(set) var previewingPrayer: Prayer?

    /// The prayer whose athan is sounding, and the civil day it belongs to.
    @ObservationIgnored private var sounding: Prayer?
    @ObservationIgnored private var soundingDayKey: String?

    /// Prayers already called for — silenced with Stop, or heard through to the end — and the day
    /// they belong to. Reset when the day rolls over.
    @ObservationIgnored private var settled: Set<Prayer> = []
    @ObservationIgnored private var settledDayKey: String?

    /// Recitation lengths by file path. Read once per file: `AVAudioPlayer` has to decode a header to
    /// answer, and the window test below asks the question every second.
    @ObservationIgnored private var cachedLengths: [String: TimeInterval] = [:]

    /// How long the recitation takes to come up to full volume.
    ///
    /// Short, but not zero. Two things arrive at once at prayer time — the notification's 18-second
    /// clip on the ringer channel and this recording on the media channel — and media is usually the
    /// louder of the two. Fading in over the handover means the athan swells rather than jumping,
    /// which is what someone opening the app mid-call actually hears as a fault.
    private static let fadeIn: TimeInterval = 0.8

    /// Whether the full-recitation asset is bundled. `AthanAudio` owns the lookup, because the
    /// notification path needs the same question answered about its own separate file, and More needs
    /// both answers together to decide whether to offer the athan at all.
    var hasBundledAudio: Bool { AthanAudio.current.hasPlayback }

    /// True while the call to prayer itself is sounding — not a picker audition.
    ///
    /// The Quran reader asks this before starting a recitation: two voices reciting at once is not
    /// something to let happen, and of the two it is obvious which one waits.
    var isSoundingAthan: Bool { isPlaying && previewingVoice == nil }

    // MARK: - The rule

    /// Which athan, if any, is in progress at `now`.
    ///
    /// Walks the five salah in order and keeps the **last** match, so if two windows ever overlap the
    /// more recent prayer wins — the call you would actually be hearing.
    /// `lengths` is a plain dictionary rather than a lookup closure on purpose. A closure written at
    /// the call site below would be inferred as `@MainActor`-isolated, and handing that to a
    /// `nonisolated` function is exactly the conversion Swift 6 refuses — it would be free to call
    /// it from off the main actor. A `Sendable` dictionary crosses that boundary without argument.
    nonisolated static func playback(
        enabled: Bool,
        timetable: PrayerTimetable,
        settled: Set<Prayer>,
        lengths: [Prayer: TimeInterval],
        now: Date
    ) -> AthanPlayback {
        guard enabled else { return .silent }
        var decision = AthanPlayback.silent
        for prayer in Prayer.salah where !settled.contains(prayer) {
            let elapsed = now.timeIntervalSince(timetable.time(for: prayer))
            guard elapsed >= 0, let length = lengths[prayer] else { continue }
            guard elapsed < min(length, AthanPlayback.latestStart) else { continue }
            decision = .sounding(prayer: prayer, offset: elapsed)
        }
        return decision
    }

    // MARK: - Driving it

    /// Call once a second (or so) while the app is foregrounded: brings what is actually sounding into
    /// line with what `playback` says should be.
    ///
    /// Being a *sync* rather than a *trigger* is what makes the hard cases fall out for free. An athan
    /// interrupted by a phone call, or cut off because the app was backgrounded, is simply out of line
    /// on the next tick and gets put back — at the right offset, because the offset is derived from the
    /// clock rather than remembered. And because no state can block the comparison, an interruption
    /// can no longer swallow the rest of the day: the old code guarded on `isPlaying`, which nothing
    /// cleared when playback was interrupted rather than finished, so one missed callback silenced
    /// every prayer until the app was relaunched.
    func syncPlayback(
        enabled: Bool,
        voice: AthanVoice,
        timetable: PrayerTimetable,
        timeZone: TimeZone,
        now: Date
    ) {
        let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
        if settledDayKey != dayKey {
            settled = []
            settledDayKey = dayKey
        }

        var recitationLengths: [Prayer: TimeInterval] = [:]
        for prayer in Prayer.salah {
            if let length = length(for: prayer, voice: voice) { recitationLengths[prayer] = length }
        }

        let decision = Self.playback(
            enabled: enabled,
            timetable: timetable,
            settled: settled,
            lengths: recitationLengths,
            now: now
        )

        switch decision {
        case .silent:
            // An audition is the user's own doing, happening on their schedule rather than the
            // timetable's. Leave it be; `AthanVoiceView` stops it when the screen goes away.
            guard previewingVoice == nil else { return }
            if player != nil || isPlaying { teardown() }

        case let .sounding(prayer, offset):
            // Asked over the audition: the athan is the appointment, the preview is browsing.
            if previewingVoice != nil { teardown() }
            let running = sounding == prayer && soundingDayKey == dayKey && player?.isPlaying == true
            guard !running else { return }
            if start(prayer: prayer, voice: voice, offset: offset) {
                sounding = prayer
                soundingDayKey = dayKey
            }
        }
    }

    /// Plays a voice on demand, so choosing a reciter is a decision made by ear rather than by
    /// reading a name off a list.
    ///
    /// Uses the ordinary recitation rather than the Fajr one: it is what a listener hears four times
    /// a day, and the Fajr take differs only by *aṣ-ṣalātu khayrun min an-nawm*, a line that says
    /// nothing about the voice. Tapping the row already sounding stops it — the same meaning a
    /// second tap carries on the Quran reader's ayah rows.
    ///
    /// **`prayer` is for the diagnostics screen and nothing else.** The voice picker leaves it at
    /// the default, which is why the paragraph above still describes what that screen does. Passing
    /// `.fajr` plays the Fajr take instead, which is the only way to confirm by ear that
    /// *aṣ-ṣalātu khayrun min an-nawm* is actually in the bundled file — a thing worth being able to
    /// check without waiting for dawn, and worth checking at all because the *notification* clip at
    /// Fajr is a known copy of the regular one (`docs/family-content-credits.md`).
    func preview(_ voice: AthanVoice, prayer: Prayer = .dhuhr) {
        // Both captured before `teardown`, which clears them. Comparing after it would make the
        // guard always pass and the second tap never stop anything.
        let wasVoice = previewingVoice
        let wasPrayer = previewingPrayer
        teardown()
        guard wasVoice != voice || wasPrayer != prayer else { return }
        if start(prayer: prayer, voice: voice, offset: 0) {
            previewingVoice = voice
            previewingPrayer = prayer
        }
    }

    /// Stops whatever is sounding without recording a decision about it. For the voice picker going
    /// away — not for the user silencing a call to prayer, which is `silence()`.
    func stop() {
        teardown()
    }

    /// The user pressing Stop on the athan banner.
    ///
    /// Distinct from `stop()` because the per-second sync would otherwise start it straight back up:
    /// the window is still open, so a bare teardown would be undone within a second and the Stop
    /// button would do visibly nothing. Marking the prayer settled is what makes Stop mean stop.
    func silence() {
        if previewingVoice == nil, let prayer = sounding, let key = soundingDayKey {
            settledDayKey = key
            settled.insert(prayer)
        }
        teardown()
    }

    // MARK: - Audio

    /// Returns whether audio actually started, which both callers need: a picker row should only show
    /// itself as sounding if something is in fact sounding, and the sync must not claim a prayer it
    /// failed to play.
    @discardableResult
    private func start(prayer: Prayer, voice: AthanVoice, offset: TimeInterval) -> Bool {
        // Clean slate first. A restart after an interruption still holds the stalled player, and a
        // failure on any path below must not leave `isPlaying` claiming something that is not
        // sounding — the banner reads that flag, and a Stop button over silence is its own bug.
        player?.stop()
        player = nil
        isPlaying = false

        guard let url = AthanAudio.playbackURL(for: prayer, voice: voice) else { return false }
        do {
            // `.playback` (rather than `.ambient`) so the adhan is heard even if the silent switch is
            // on — the same choice virtually every other adhan app makes, since a missed call to
            // prayer defeats the point. `.duckOthers` politely lowers (not silences) other audio.
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            // Belt and braces: the window was computed from this file's own length, but a seek past
            // the end would silently play nothing and leave `isPlaying` lying.
            guard offset < newPlayer.duration else { return false }
            newPlayer.delegate = self
            newPlayer.currentTime = offset
            newPlayer.volume = 0
            player = newPlayer
            newPlayer.play()
            newPlayer.setVolume(1, fadeDuration: Self.fadeIn)
            isPlaying = true
            return true
        } catch {
            isPlaying = false
            return false
        }
    }

    private func teardown() {
        player?.stop()
        player = nil
        isPlaying = false
        previewingVoice = nil
        previewingPrayer = nil
        sounding = nil
        soundingDayKey = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// This voice's recitation length for this prayer, or `nil` if there is nothing to play. Goes
    /// through `AthanAudio.playbackURL` rather than guessing a filename, so Fajr's fallback to the
    /// ordinary recording is measured as the file that will actually sound.
    private func length(for prayer: Prayer, voice: AthanVoice) -> TimeInterval? {
        guard let url = AthanAudio.playbackURL(for: prayer, voice: voice) else { return nil }
        if let cached = cachedLengths[url.path] { return cached }
        guard let probe = try? AVAudioPlayer(contentsOf: url) else { return nil }
        cachedLengths[url.path] = probe.duration
        return probe.duration
    }

    /// Whether reaching the end of playback should record the prayer as answered.
    ///
    /// Separated out as arithmetic because the rule matters and the delegate callback around it
    /// cannot be exercised without a real audio device. Two things stop a finish from counting: an
    /// unsuccessful one, which means the recitation was cut off rather than heard, and a preview,
    /// which must never mark a real prayer as called.
    ///
    /// `nonisolated` so the tests can call it without hopping to the main actor for a boolean.
    nonisolated static func finishSettlesPrayer(successfully flag: Bool, isPreviewing: Bool) -> Bool {
        flag && !isPreviewing
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            // Heard to the end counts as called. Without this the sync could see a window that is
            // open by a fraction of a second and start the recitation again for that fraction.
            //
            // Only on a *successful* finish, though, and the distinction is the whole point of
            // reading `flag`. It is false when playback ended because the decoder gave up partway,
            // and a recitation cut off seven seconds in was not heard. Settling it there would make
            // one bad moment permanent: that prayer would stay silent for the rest of the day, which
            // is precisely the failure this rewrite set out to remove. Left unsettled, the next tick
            // of the sync finds the window still open and resumes at the true elapsed offset.
            if Self.finishSettlesPrayer(successfully: flag, isPreviewing: self.previewingVoice != nil),
               let prayer = self.sounding, let key = self.soundingDayKey {
                self.settledDayKey = key
                self.settled.insert(prayer)
            }
            self.teardown()
        }
    }

    /// A decode failure part-way through the recitation.
    ///
    /// Deliberately does not settle the prayer, for the same reason an unsuccessful finish doesn't:
    /// the call was cut off, not answered. Tearing down alone leaves the window open, so the sync
    /// picks it up again on its next tick at the offset the muezzin would actually be at.
    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor in
            self.teardown()
        }
    }
}
