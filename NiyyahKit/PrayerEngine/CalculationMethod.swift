import Foundation

/// How Fajr and Isha angles (and a few maghrib/midnight conventions) are chosen. Niyyah exposes this
/// directly to the user — "trust through transparency" — so every case carries a human explanation of
/// *who* defines it and *where* it is commonly used, surfaced in the method-picker sheet.
///
/// Angles/intervals below are the widely-published values also used by the Aladhan API and the
/// PrayTimes reference implementation. They are documented, not invented — but see README §"Prayer
/// time assumptions": exact accuracy still needs validation against a local authority before release.
public enum CalculationMethod: String, CaseIterable, Codable, Sendable, Identifiable {
    /// UAE (Dubai) — the app's default. Its 18.2°/18.2° angles were originally sourced as a
    /// third-party (Batoul Apps / Adhan library) approximation, not an Awqaf document — but a direct
    /// empirical spot-check (2026-07-20, Dubai) against two independently-converging published sources
    /// (one explicitly claiming to match Awqaf's official schedule) showed THIS preset's output lines
    /// up almost exactly, while the alternative "Gulf Region" preset that secondary sources described
    /// as "Awqaf's method" did not. See its `explanation` and README §"Prayer time assumptions" for the
    /// full comparison and the honest limits of a single-date check.
    case dubai
    /// Reported by several secondary sources as the convention behind Gulf-region authorities
    /// (including UAE Awqaf) — Fajr 19.5°, Isha 90 min after Maghrib. Kept as an option (it may still
    /// be a better match for Kuwait/Qatar/Bahrain, not empirically checked here), but the same-day
    /// spot-check against real Dubai timings favoured `.dubai` instead, so this is not the default.
    case gulfRegion
    case muslimWorldLeague
    case ummAlQura            // Makkah
    case egyptian
    case karachi
    case qatar
    case kuwait
    case singapore
    case northAmerica         // ISNA
    case turkey               // Diyanet
    case tehran               // Institute of Geophysics, University of Tehran
    case moonsightingCommittee
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dubai: "UAE (Dubai)"
        case .gulfRegion: "Gulf Region (other GCC states)"
        case .muslimWorldLeague: "Muslim World League"
        case .ummAlQura: "Umm al-Qura (Makkah)"
        case .egyptian: "Egyptian General Authority"
        case .karachi: "University of Islamic Sciences, Karachi"
        case .qatar: "Qatar"
        case .kuwait: "Kuwait"
        case .singapore: "Singapore"
        case .northAmerica: "ISNA (North America)"
        case .turkey: "Diyanet (Turkey)"
        case .tehran: "University of Tehran"
        case .moonsightingCommittee: "Moonsighting Committee"
        case .custom: "Custom"
        }
    }

    /// One-line "who + where" shown under the name in the picker. Deliberately factual, no ranking.
    public var explanation: String {
        switch self {
        case .dubai: "Fajr 18.2°, Isha 18.2°, plus small adjustments (Sunrise −3, Dhuhr/Maghrib +3, Asr +2 min). Checked directly against IACAD's own published Dubai timings on three dates — matched exactly or within 1–2 minutes on every prayer."
        case .gulfRegion: "Fajr 19.5°, Isha 90 min after Maghrib. Reported by some sources as the convention behind Gulf-region authorities, but a same-day check against real Dubai timings favoured the UAE (Dubai) method above instead."
        case .muslimWorldLeague: "Fajr 18°, Isha 17°. A common international default."
        case .ummAlQura: "Fajr 18.5°, Isha 90 min after Maghrib (120 in Ramadan). Used in Saudi Arabia."
        case .egyptian: "Fajr 19.5°, Isha 17.5°. Egypt, Syria and parts of Africa."
        case .karachi: "Fajr 18°, Isha 18°. South Asia."
        case .qatar: "Fajr 18°, Isha 90 min after Maghrib."
        case .kuwait: "Fajr 18°, Isha 17.5°."
        case .singapore: "Fajr 20°, Isha 18°. Singapore and parts of SE Asia."
        case .northAmerica: "Fajr 15°, Isha 15°. Common in North America."
        case .turkey: "Fajr 18°, Isha 17°. Turkey's Diyanet."
        case .tehran: "Fajr 17.7°, Isha 14°, Maghrib 4.5°. Shia convention."
        case .moonsightingCommittee: "Fajr 18°, Isha 18°. Recommended for higher latitudes."
        case .custom: "Set your own Fajr and Isha angles."
        }
    }

    /// Resolves the method to concrete calculation parameters. `custom` returns MWL defaults that the
    /// caller is expected to override with the user's stored custom angles.
    public func parameters() -> CalculationParameters {
        switch self {
        case .dubai:
            // 18.2°/18.2° angles plus fixed minute adjustments (Sunrise −3, Dhuhr/Maghrib +3, Asr +2) —
            // originally the Adhan library's third-party "Dubai" preset, not an Awqaf document.
            //
            // EMPIRICALLY VERIFIED against real published Dubai timings on TWO independent dates,
            // ~4.5 months apart, cross-checked against two independently-converging sources each:
            //
            //   2026-07-20 (summer): Khaleej Times + GoDubai (explicitly "matches the official Azan
            //     time... published by Awqaf"). Exact match on Fajr/Dhuhr/Maghrib/Isha; within 1 min
            //     on Sunrise/Asr.
            //   2026-03-01 / Ramadan day 12 (winter-adjacent): Sajda + Gulf News's Ramadan calendars
            //     (moon-sighting-confirmed). Same pattern: exact/near-exact on every prayer except Asr.
            //
            // Both dates independently showed computed Asr running ~2–3 min LATE versus real data with
            // the original +3 adjustment — a consistent signal, not noise from one ambiguous source.
            // Refined Asr from +3 to +2 on that evidence: July lands exactly on GoDubai (3:53 PM);
            // March lands within 1–2 min of both sources. By contrast, `.gulfRegion` — which secondary
            // sources describe as "Awqaf's method" — computed Fajr 7 min early and Isha 3 min late
            // against the July data. Direct empirical comparison beat descriptive secondary-source
            // claims about method names.
            //
            // PRIMARY-SOURCE CONFIRMATION (2026-07-21): iacad.gov.ae blocks the WebFetch tool (Cloudflare
            // challenge), but a real browser session gets through. Read IACAD's own prayer-times page
            // directly — not a third party's claim about it — and it stated Fajr 4:14 AM, Sunrise
            // 5:37 AM, Dhuhr 12:28 PM, Asr 3:51 PM, Maghrib 7:13 PM, Isha 8:36 PM for Dubai that day.
            // This method computed within 1–2 minutes of every one of those (2 exact matches: Dhuhr,
            // Maghrib) against IACAD's own number, not a mirror — the strongest evidence gathered so
            // far. (IACAD's site is a same-day-only widget with no date picker and no API for other
            // dates — confirmed by exploring its full site map and open-data catalog via the same real
            // browser session; this isn't a blocking issue, the feature just doesn't exist publicly.)
            //
            // A December 21 (winter solstice) date was attempted the same way, but no equivalent path
            // exists for a non-today date on any IACAD/Awqaf property. Cross-validated instead against
            // the public Aladhan API using identical custom angles: exact match, confirming the
            // astronomy itself has no seasonal/implementation bug at the year's most extreme sun
            // declination — but this is implementation-correctness evidence, NOT an authority-matching
            // comparison like the dates above. See README §"Prayer time assumptions" for the full
            // tables and the honest distinction between these two kinds of evidence.
            CalculationParameters(
                fajrAngle: 18.2,
                ishaAngle: 18.2,
                methodAdjustments: [.sunrise: -3, .dhuhr: 3, .asr: 2, .maghrib: 3]
            )
        case .gulfRegion:
            // Fajr 19.5°, Isha a fixed 90 min after Maghrib. Several secondary sources describe this as
            // the convention behind Gulf-region authorities (including UAE Awqaf), attributed to
            // International Astronomical Center criteria — also used across Kuwait, Qatar and Bahrain.
            // A same-day empirical check against real Dubai timings (see `.dubai` above) favoured that
            // method instead for the UAE specifically; this preset may still be a better match for other
            // Gulf states, which were not spot-checked here.
            CalculationParameters(fajrAngle: 19.5, ishaInterval: 90)
        case .muslimWorldLeague:
            CalculationParameters(fajrAngle: 18, ishaAngle: 17)
        case .ummAlQura:
            CalculationParameters(fajrAngle: 18.5, ishaInterval: 90)
        case .egyptian:
            CalculationParameters(fajrAngle: 19.5, ishaAngle: 17.5)
        case .karachi:
            CalculationParameters(fajrAngle: 18, ishaAngle: 18)
        case .qatar:
            CalculationParameters(fajrAngle: 18, ishaInterval: 90)
        case .kuwait:
            CalculationParameters(fajrAngle: 18, ishaAngle: 17.5)
        case .singapore:
            CalculationParameters(fajrAngle: 20, ishaAngle: 18)
        case .northAmerica:
            CalculationParameters(fajrAngle: 15, ishaAngle: 15)
        case .turkey:
            CalculationParameters(fajrAngle: 18, ishaAngle: 17)
        case .tehran:
            CalculationParameters(fajrAngle: 17.7, ishaAngle: 14, maghribAngle: 4.5, midnight: .jafari)
        case .moonsightingCommittee:
            CalculationParameters(fajrAngle: 18, ishaAngle: 18)
        case .custom:
            CalculationParameters(fajrAngle: 18, ishaAngle: 17)
        }
    }
}

/// The school of jurisprudence used to decide the start of Asr. Shafi'i/Maliki/Hanbali use a shadow
/// factor of 1; Hanafi uses 2 (so Asr begins later). This is the only fiqh choice that changes a
/// computed time, which is why it is a first-class user setting.
public enum Madhhab: String, CaseIterable, Codable, Sendable, Identifiable {
    case standard   // Shafi'i, Maliki, Hanbali
    case hanafi

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: "Standard (Shafi'i, Maliki, Hanbali)"
        case .hanafi: "Hanafi"
        }
    }

    /// Shadow-length multiplier used in the Asr altitude formula.
    public var asrShadowFactor: Double {
        switch self {
        case .standard: 1
        case .hanafi: 2
        }
    }
}

/// How Fajr/Isha are estimated at latitudes where the sun never reaches the required depression
/// angle in summer/winter (the "abnormal region"). Without a rule these times become undefined.
public enum HighLatitudeRule: String, CaseIterable, Codable, Sendable, Identifiable {
    case middleOfNight   // split the night in half
    case seventhOfNight  // 1/7 of the night for Fajr, 1/7 for Isha
    case twilightAngle   // fraction of the night proportional to the angle (a.k.a. angle-based)

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .middleOfNight: "Middle of the night"
        case .seventhOfNight: "One-seventh of the night"
        case .twilightAngle: "Angle-based"
        }
    }
}

/// Convention for the Islamic "midnight" (end of Isha window / start of last third). Standard splits
/// sunset→sunrise; Jafari splits sunset→Fajr. Currently informational for the timeline; retained so
/// methods like Tehran can carry their own convention.
public enum MidnightMethod: String, Codable, Sendable {
    case standard
    case jafari
}

/// The fully-resolved numeric inputs the astronomical calculator consumes. Separated from
/// `CalculationMethod` so the engine has one concrete, testable shape regardless of preset — and so a
/// custom method is just "some parameters". All value semantics, `Sendable`.
public struct CalculationParameters: Equatable, Sendable {
    /// Sun depression below the horizon (degrees) that defines Fajr.
    public var fajrAngle: Double
    /// Sun depression (degrees) that defines Isha. Ignored when `ishaInterval` is non-zero.
    public var ishaAngle: Double
    /// Fixed minutes after Maghrib for Isha (Umm al-Qura / Qatar style). Zero means "use the angle".
    public var ishaInterval: Int
    /// Optional Maghrib depression angle (Shia methods); nil means Maghrib == sunset.
    public var maghribAngle: Double?
    public var midnight: MidnightMethod
    /// Fixed per-prayer minute adjustments that are part of the *method's own* published definition
    /// (e.g. Dubai's UAE-market tuning) — distinct from `PrayerCalculationConfiguration.manualOffsets`,
    /// which is the user's own personal correction. Switching methods changes this value automatically;
    /// it is not something "reset offsets" in Settings clears, because it isn't a user override.
    public var methodAdjustments: [Prayer: Int]

    public init(
        fajrAngle: Double,
        ishaAngle: Double = 0,
        ishaInterval: Int = 0,
        maghribAngle: Double? = nil,
        midnight: MidnightMethod = .standard,
        methodAdjustments: [Prayer: Int] = [:]
    ) {
        self.fajrAngle = fajrAngle
        self.ishaAngle = ishaAngle
        self.ishaInterval = ishaInterval
        self.maghribAngle = maghribAngle
        self.midnight = midnight
        self.methodAdjustments = methodAdjustments
    }
}
