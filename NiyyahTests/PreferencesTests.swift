import XCTest
@testable import Niyyah

/// Tests for prayer-time settings resolution and the persistence round-trips (the App Group codable
/// shapes the widget depends on).
final class PreferencesTests: XCTestCase {

    func testCustomMethodUsesCustomAngles() {
        let prefs = PrayerPreferences(method: .custom, customFajrAngle: 16.5, customIshaAngle: 14)
        let params = prefs.configuration.parameters
        XCTAssertEqual(params.fajrAngle, 16.5)
        XCTAssertEqual(params.ishaAngle, 14)
    }

    func testPresetMethodResolvesKnownAngles() {
        XCTAssertEqual(PrayerPreferences(method: .gulfRegion).configuration.parameters.fajrAngle, 19.5)
        XCTAssertEqual(PrayerPreferences(method: .gulfRegion).configuration.parameters.ishaInterval, 90)
        XCTAssertEqual(PrayerPreferences(method: .dubai).configuration.parameters.fajrAngle, 18.2)
        XCTAssertEqual(PrayerPreferences(method: .northAmerica).configuration.parameters.fajrAngle, 15)
        XCTAssertEqual(PrayerPreferences(method: .ummAlQura).configuration.parameters.ishaInterval, 90)
    }

    func testDefaultMethodIsDubai() {
        // Locks in the app's actual out-of-the-box behaviour: a fresh install (no args) must compute
        // times with `.dubai` — the method empirically verified (2026-07-20) against real published
        // Dubai timings, not `.gulfRegion` (which secondary sources describe as "Awqaf's method" but
        // which computed noticeably further from the real data on the date checked).
        XCTAssertEqual(PrayerPreferences().method, .dubai)
    }

    func testDubaiMethodCarriesUAEPublishedAdjustments() {
        // The default "Dubai" preset: a fixed Sunrise −3 / Dhuhr +3 / Asr +1 / Maghrib +3 / Isha −1
        // minute adjustment, no adjustment to Fajr. This is the best-fit integer per prayer across a
        // full month (31 days) of real Dubai timings from Athan Pro's calendar — see
        // `CalculationMethod.dubai`'s parameters() case comment and
        // `PrayerEngineTests.testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026` for the derivation.
        // Asr and Isha were both refined from an earlier, smaller-sample fit (+2 and 0 respectively).
        let adjustments = PrayerPreferences(method: .dubai).configuration.parameters.methodAdjustments
        XCTAssertEqual(adjustments, [.sunrise: -3, .dhuhr: 3, .asr: 1, .maghrib: 3, .isha: -1])
    }

    func testOtherMethodsCarryNoMethodAdjustmentsByDefault() {
        // Only the default "Dubai" preset has a published method-level tuning today; `.gulfRegion` and
        // other presets must stay untouched (no fabricated adjustment numbers).
        XCTAssertTrue(PrayerPreferences(method: .gulfRegion).configuration.parameters.methodAdjustments.isEmpty)
        XCTAssertTrue(PrayerPreferences(method: .muslimWorldLeague).configuration.parameters.methodAdjustments.isEmpty)
        XCTAssertTrue(PrayerPreferences(method: .ummAlQura).configuration.parameters.methodAdjustments.isEmpty)
    }

    func testMadhhabFeedsIntoConfiguration() {
        let hanafi = PrayerPreferences(madhhab: .hanafi).configuration
        XCTAssertEqual(hanafi.madhhab.asrShadowFactor, 2)
    }

    func testPrayerPreferencesCodableRoundTrip() throws {
        let prefs = PrayerPreferences(
            method: .karachi,
            madhhab: .hanafi,
            highLatitudeRule: .seventhOfNight,
            manualOffsets: [.fajr: -2, .isha: 3]
        )
        let data = try JSONEncoder().encode(prefs)
        let decoded = try JSONDecoder().decode(PrayerPreferences.self, from: data)
        XCTAssertEqual(prefs, decoded)
        XCTAssertEqual(decoded.manualOffsets[.fajr], -2)
    }

    func testSharedContextCodableRoundTrip() throws {
        let context = SharedPrayerContext(
            location: LocationSnapshot(coordinates: .dubai, placeName: "Dubai", timeZoneIdentifier: "Asia/Dubai", isManual: true),
            preferences: PrayerPreferences(method: .egyptian),
            notifications: NotificationPreferences(isEnabled: true, enabledPrayers: [.fajr, .maghrib], preReminderMinutes: 10)
        )
        let data = try JSONEncoder().encode(context)
        let decoded = try JSONDecoder().decode(SharedPrayerContext.self, from: data)
        XCTAssertEqual(context.location, decoded.location)
        XCTAssertEqual(context.preferences, decoded.preferences)
        XCTAssertEqual(decoded.notifications.enabledPrayers, [.fajr, .maghrib])
    }

    func testPersistedSettingsCodableRoundTrip() throws {
        var settings = PersistedSettings.default
        settings.language = .arabic
        settings.colorScheme = .dark
        settings.onboardingCompleted = true
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
        XCTAssertEqual(settings, decoded)
    }

    func testPersistedSettingsDecodesWithoutAthanEnabledKey() throws {
        // Simulates settings JSON persisted before `athanEnabled` existed (pre-2026-07-24 installs) —
        // must still decode, defaulting the new field to `true`, instead of failing the whole decode
        // and silently resetting every other setting back to `.default` (home location included).
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(PersistedSettings.default)) as! [String: Any]
        XCTAssertNotNil(json.removeValue(forKey: "athanEnabled"))
        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
        XCTAssertTrue(decoded.athanEnabled)
    }

    func testPersistedSettingsDecodesWithoutCompanionFeatureKeys() throws {
        // Same rationale as the athanEnabled migration test, for the three fields added alongside the
        // companion features (adhkarWidgetEnabled, hadithOfDayEnabled, playAthanDuringFocus).
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(PersistedSettings.default)) as! [String: Any]
        for key in ["adhkarWidgetEnabled", "hadithOfDayEnabled", "playAthanDuringFocus"] {
            XCTAssertNotNil(json.removeValue(forKey: key))
        }
        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)
        XCTAssertTrue(decoded.adhkarWidgetEnabled)
        XCTAssertTrue(decoded.hadithOfDayEnabled)
        XCTAssertFalse(decoded.playAthanDuringFocus)
    }

    // MARK: - Prayer Intelligence (Milestone 1: the flag only)

    func testPrayerIntelligenceDefaultsOff() {
        // The feature must arrive switched off for everyone, including on a fresh install. This is
        // the whole point of adding the flag before the feature: anything built on top of it is
        // invisible until someone deliberately turns it on.
        XCTAssertFalse(PrayerIntelligencePreferences().isEnabled)
        XCTAssertFalse(PersistedSettings.default.prayerIntelligence.isEnabled)
    }

    func testPersistedSettingsDecodesWithoutPrayerIntelligenceKey() throws {
        // The real risk in Milestone 1. Every existing install has settings JSON written by a build
        // that has never heard of Prayer Intelligence; if the new key were decoded strictly, that
        // whole blob would fail to decode and silently reset the user's calculation method, their
        // reminders and their Family limits. Same migration guarantee the athan and companion-feature
        // keys already have.
        var json = try JSONSerialization.jsonObject(
            with: JSONEncoder().encode(PersistedSettings.default)
        ) as! [String: Any]
        XCTAssertNotNil(json.removeValue(forKey: "prayerIntelligence"))

        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(PersistedSettings.self, from: data)

        XCTAssertFalse(decoded.prayerIntelligence.isEnabled)
        // And nothing else was disturbed on the way through.
        XCTAssertEqual(decoded.prayer.method, PersistedSettings.default.prayer.method)
        XCTAssertEqual(decoded.family, PersistedSettings.default.family)
        XCTAssertEqual(decoded.quran, PersistedSettings.default.quran)
    }

    func testPrayerIntelligenceSurvivesARoundTrip() throws {
        var settings = PersistedSettings.default
        settings.prayerIntelligence.isEnabled = true
        let decoded = try JSONDecoder().decode(
            PersistedSettings.self, from: JSONEncoder().encode(settings)
        )
        XCTAssertTrue(decoded.prayerIntelligence.isEnabled)
    }

    func testEnablingPrayerIntelligenceTouchesNothingElse() {
        // The gating claim, tested where it can actually be tested. Turning the feature on must be a
        // leaf change: if enabling it altered any other preference, "flag off == the app as it
        // shipped" would stop being true the moment someone toggled it on and off again.
        let off = PersistedSettings.default
        var on = off
        on.prayerIntelligence.isEnabled = true

        XCTAssertTrue(on.prayerIntelligence.isEnabled)
        XCTAssertFalse(off.prayerIntelligence.isEnabled)

        XCTAssertEqual(on.prayer, off.prayer)
        XCTAssertEqual(on.notifications, off.notifications)
        XCTAssertEqual(on.family, off.family)
        XCTAssertEqual(on.quran, off.quran)
        XCTAssertEqual(on.language, off.language)
        XCTAssertEqual(on.colorScheme, off.colorScheme)
        XCTAssertEqual(on.trackingEnabled, off.trackingEnabled)
        XCTAssertEqual(on.athanEnabled, off.athanEnabled)
        XCTAssertEqual(on.liveActivityEnabled, off.liveActivityEnabled)
        XCTAssertEqual(on.adhkarWidgetEnabled, off.adhkarWidgetEnabled)
        XCTAssertEqual(on.hadithOfDayEnabled, off.hadithOfDayEnabled)
        XCTAssertEqual(on.playAthanDuringFocus, off.playAthanDuringFocus)
        XCTAssertEqual(on.prepareCardEnabled, off.prepareCardEnabled)

        // Turning it back off returns the settings to exactly what shipped.
        on.prayerIntelligence.isEnabled = false
        XCTAssertEqual(on, off)
    }

    func testSharedPrayerContextDecodesWithoutAdhkarWidgetEnabledKey() throws {
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(SharedPrayerContext())) as! [String: Any]
        XCTAssertNotNil(json.removeValue(forKey: "adhkarWidgetEnabled"))
        let data = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(SharedPrayerContext.self, from: data)
        XCTAssertTrue(decoded.adhkarWidgetEnabled)
    }

    func testSharedStoreWritesAndReadsThroughInjectedDefaults() {
        let suiteName = "test.niyyah.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = SharedStore(defaults: defaults)
        XCTAssertNil(store.readContext())

        let context = SharedPrayerContext(location: .placeholder, preferences: PrayerPreferences(method: .singapore))
        store.writeContext(context)
        XCTAssertEqual(store.readContext()?.preferences.method, .singapore)
    }
}
