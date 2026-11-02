import AVFoundation

/// Plays the full call to prayer (adhan) in-app at prayer time.
///
/// **Documented limitation**: iOS local notifications can only carry a custom sound up to ~30 seconds
/// — nowhere near a real adhan's length — so a complete recitation can only play through this
/// `AVAudioPlayer` while Niyyah is actually open (foreground) at the moment a prayer begins. If the
/// app isn't open then, nothing plays; the at-time notification (`NotificationScheduler`) still fires
/// with its own short sound regardless. This mirrors the same "no push server, foreground-only" honest
/// limitation already documented for the Live Activity.
///
/// Asks `AthanAudio` for the bundled recitation; if none is present, `hasBundledAudio` is `false` and
/// `checkAndPlay` is a no-op — the scheduling/dedup machinery works standalone, so a licensed file can
/// be dropped in later without any other code changes. More hides its athan controls in that state,
/// so the toggle is never offered for an athan that cannot play.
@MainActor
@Observable
final class AthanPlayer: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private(set) var isPlaying = false

    /// `dayKey.prayer` pairs already handled today (played, or found past the trigger window), so the
    /// once-a-second tick that drives this doesn't retrigger mid-playback or hours later.
    @ObservationIgnored private var handledKeys: Set<String> = []

    /// How long after a prayer's start we'll still treat it as "now" and play (covers the tick
    /// granularity plus minor scheduling jitter, without firing for a prayer time long past).
    private let triggerWindow: TimeInterval = 20

    /// Whether the full-recitation asset is bundled. `AthanAudio` owns the lookup, because the
    /// notification path needs the same question answered about its own separate file, and More needs
    /// both answers together to decide whether to offer the athan at all.
    var hasBundledAudio: Bool { AthanAudio.current.hasPlayback }

    /// Call once a second (or so) while the app is foregrounded. Plays the adhan the first time `now`
    /// lands within `triggerWindow` of an unhandled salah time in `timetable`.
    func checkAndPlay(enabled: Bool, timetable: PrayerTimetable, timeZone: TimeZone, now: Date) {
        guard enabled, !isPlaying else { return }
        let dayKey = DayKey.string(for: timetable.day, timeZone: timeZone)
        for prayer in Prayer.salah {
            let key = "\(dayKey).\(prayer.rawValue)"
            guard !handledKeys.contains(key) else { continue }
            let delta = now.timeIntervalSince(timetable.time(for: prayer))
            guard delta >= 0 else { continue }
            handledKeys.insert(key)
            if delta <= triggerWindow {
                play(for: prayer)
                return // one at a time; the dedup set keeps this from re-firing for the same prayer.
            }
        }
    }

    private func play(for prayer: Prayer) {
        guard let url = AthanAudio.playbackURL(for: prayer) else { return }
        do {
            // `.playback` (rather than `.ambient`) so the adhan is heard even if the silent switch is
            // on — the same choice virtually every other adhan app makes, since a missed call to
            // prayer defeats the point. `.duckOthers` politely lowers (not silences) other audio.
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            player = newPlayer
            newPlayer.play()
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    /// Lets the user silence a currently-playing adhan (e.g. a "Stop" affordance in the UI).
    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.player = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
