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
        XCTAssertEqual(PrayerPreferences(method: .dubai).configuration.parameters.fajrAngle, 18.2)
        XCTAssertEqual(PrayerPreferences(method: .northAmerica).configuration.parameters.fajrAngle, 15)
        XCTAssertEqual(PrayerPreferences(method: .ummAlQura).configuration.parameters.ishaInterval, 90)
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
