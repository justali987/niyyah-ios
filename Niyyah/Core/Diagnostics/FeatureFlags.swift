import Foundation

/// Features whose code ships in 1.0 but whose controls do not.
///
/// Each flag here is a deliberate decision to withhold a feature from the first public release
/// *without* deleting it, taken by the owner on 14 December 2026. The distinction matters: a
/// deleted feature has to be rebuilt and re-reviewed, while a flagged one is re-enabled by
/// flipping a `false` to a `true` and shipping. Nothing behind these flags is dead code —
/// it compiles, its tests run on every CI build, and its assets stay in the bundle.
///
/// The rule for anything added here: the flag gates **presentation only**. Scheduling, planning
/// and model layers read it too where leaving them unguarded would act on a preference the user
/// can no longer see, but no type is deleted and no test is removed. A flag that required
/// `#if` blocks or stubbed-out call sites would be the deletion it was meant to avoid.
///
/// Both flags also have to survive a stored preference that is already `true`. These features
/// shipped to internal TestFlight and were switched on there, so a build that merely hid the
/// control would leave early testers inside a feature with no way out. Every read is therefore
/// `FeatureFlags.x && storedPreference`, never the stored preference alone.
enum FeatureFlags {

    /// The continuous mushaf page in the Quran reader.
    ///
    /// Withheld because the rendering is not right yet and the fix is not a small one. The
    /// measured cause is in `docs/family-content-credits.md`: the IndoPak text needs 18 Unicode
    /// scalars that DigitalKhattNewMadina has no glyph for, used 15,140 times across the Quran,
    /// and a missing glyph ends the shaping run — which is why words break mid-word. It also
    /// has 108 places where two waqf marks stack, and only Scheherazade carries the `mkmk`
    /// pairs to position them.
    ///
    /// `QuranScript.rendered(preferred:mushafMode:)` already forces Uthmani in mushaf mode for
    /// exactly this reason, and Uthmani needs none of the missing glyphs. What is unverified is
    /// whether the page then *looks* like a mushaf — justification, line breaks and the frame
    /// — and that could not be checked before release. So it waits for a version that can be
    /// looked at properly rather than shipping as the one screen in Rahmah that is visibly off.
    ///
    /// The ordinary surah reader is untouched by this. The Quran tab, search, bookmarks,
    /// translation and recitation all stay exactly as they are; only the "Mushaf page" toggle
    /// leaves the display sheet.
    static let mushafPage = false

    /// The `AlarmKit` prayer-time alarm.
    ///
    /// Withheld because of what it does on a real device rather than what its API promised. It
    /// was built to solve a genuine problem — iOS stops a notification's sound when the banner
    /// retracts, so the adhan was being cut off after a few seconds — and `AlarmKit` does play
    /// the full recitation. But it plays it as a full-screen Clock-style alarm with an alarm
    /// icon, and on iOS 26.1 it repeats until Stop is slid. The owner's verdict on 14 December
    /// 2026 was that *"the alarm system just loops everything"*, and before that *"it should
    /// come out as an app notification"*.
    ///
    /// Neither behaviour is something Rahmah can change. The alarm UI is the facility, not a
    /// style applied to it, and `AlarmConfiguration` and `AlarmPresentation` expose no control
    /// over repetition. So the feature is correct code for a delivery mechanism the app does
    /// not want. The replacement is a chain of notification segments — see
    /// `NotificationPlanner` — which keeps the adhan inside a notification where it belongs.
    ///
    /// Kept rather than deleted because iOS changed this behaviour once already: 26.0 played a
    /// custom alarm sound once and 26.1 repeats it. If a later release restores the first
    /// behaviour, or adds a repetition control, this becomes the better path again and the only
    /// work needed is flipping this flag.
    static let prayerTimeAlarm = false

    /// Nearby prayer spaces — the mosque and musalla finder.
    ///
    /// Withheld from 1.0 by the owner on 16 December 2026: *"the pray area and mosque finder
    /// mostly doesn't work"*. The feature depends on an Overpass/Foursquare lookup against the
    /// phone's live location, and when that returns nothing useful — which the owner reports is
    /// the common case — the card is a control that does nothing. Shipping a visibly broken
    /// finder is worse for a first impression than not offering one, so it waits for a version
    /// whose data source has been made reliable.
    ///
    /// This gates **presentation only**, in three places: the Today card
    /// (`TodayView`), the Journey "Nearby prayer spaces" row (`JourneyView`), and the toggle that
    /// turns the whole thing on (`MoreView`). The `NearbyPrayerSpacesModel`, the providers, the
    /// CloudKit repository and the movement-monitoring task all stay — nothing is deleted, and
    /// the stored `prayerIntelligencePreferences.isEnabled` is left as the user set it, so the
    /// finder returns exactly as it was when the flag is flipped back.
    ///
    /// As with the other flags, every read is `FeatureFlags.nearbyPrayerSpaces && storedPreference`
    /// rather than the preference alone, so an internal tester who had the feature switched on is
    /// not left with a half-working card and no way to dismiss it.
    static let nearbyPrayerSpaces = false

    /// The Quran reader tab.
    ///
    /// Withheld from 1.0 by the owner on 26 December 2026, to get to a launchable build: *"remove
    /// quran reading too / disable for the time being so we are ready to launch"*. This takes the
    /// whole Quran tab out of the tab bar — the surah reader, search and bookmarks — leaving the
    /// four-tab spine Today / Qibla / Journey / More. The mushaf page inside it was already withheld
    /// (`mushafPage`); this withholds the reader around it as well.
    ///
    /// **The Ayah widget is deliberately kept.** The owner chose to leave the Lock/Home-screen
    /// verse-of-the-day in place: it reads its own `AyahCache`, renders Uthmani in Amiri Quran with
    /// no dependency on the reader, and is a calm glanceable surface rather than a reading
    /// interface. Its deep link (`niyyah://quran`) falls back to Today while the tab is hidden —
    /// see `AppModel.handleURL` — so a tap never lands on a tab that is not there.
    ///
    /// Gates presentation only. `AppTab.quran` stays in the enum (the widget URL mapping and
    /// `AppTabTests` refer to it), the `QuranView` and every model, service and font stay compiled,
    /// and `AyahWidgetContent` keeps filling the cache. Flip this to `true` and the tab returns
    /// exactly as it was.
    static let quranTab = false
}
