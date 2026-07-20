import Foundation

/// How Fajr and Isha angles (and a few maghrib/midnight conventions) are chosen. Niyyah exposes this
/// directly to the user — "trust through transparency" — so every case carries a human explanation of
/// *who* defines it and *where* it is commonly used, surfaced in the method-picker sheet.
///
/// Angles/intervals below are the widely-published values also used by the Aladhan API and the
/// PrayTimes reference implementation. They are documented, not invented — but see README §"Prayer
/// time assumptions": exact accuracy still needs validation against a local authority before release.
public enum CalculationMethod: String, CaseIterable, Codable, Sendable, Identifiable {
    /// UAE / Gulf Region — the app's default. See its `explanation` and README §"Prayer time
    /// assumptions" for sourcing: this is the convention reported (via multiple independent secondary
    /// sources — Dubai's IACAD site itself blocks automated fetching) to underlie IACAD/Awqaf's
    /// published UAE timings, not a guess.
    case gulfRegion
    case muslimWorldLeague
    case ummAlQura            // Makkah
    case egyptian
    case karachi
    /// A DIFFERENT, 18.2°/18.2° UAE-labelled preset that the Aladhan API's own documentation states is
    /// "not an official calculation" — a third-party (Batoul Apps / Adhan library) research
    /// approximation. Kept as an option since some apps do use it, but `.gulfRegion` is the default.
    case dubai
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
        case .gulfRegion: "UAE / Gulf Region (Awqaf)"
        case .muslimWorldLeague: "Muslim World League"
        case .ummAlQura: "Umm al-Qura (Makkah)"
        case .egyptian: "Egyptian General Authority"
        case .karachi: "University of Islamic Sciences, Karachi"
        case .dubai: "Dubai (18.2°, unofficial)"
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
        case .gulfRegion: "Fajr 19.5°, Isha 90 min after Maghrib. The convention behind IACAD/Awqaf's published UAE timings (also used across Kuwait, Qatar, Bahrain) — though each authority still tunes its own table by a further 1–5 minutes, so add a manual offset below if yours differs."
        case .muslimWorldLeague: "Fajr 18°, Isha 17°. A common international default."
        case .ummAlQura: "Fajr 18.5°, Isha 90 min after Maghrib (120 in Ramadan). Used in Saudi Arabia."
        case .egyptian: "Fajr 19.5°, Isha 17.5°. Egypt, Syria and parts of Africa."
        case .karachi: "Fajr 18°, Isha 18°. South Asia."
        case .dubai: "Fajr 18.2°, Isha 18.2°, plus small adjustments (Sunrise −3, Dhuhr/Asr/Maghrib +3 min). A research approximation (not an official government calculation) used by some UAE apps."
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
        case .gulfRegion:
            // Fajr 19.5°, Isha a fixed 90 min after Maghrib. Corroborated across multiple independent
            // secondary sources as the convention behind IACAD's (Dubai's Islamic Affairs & Charitable
            // Activities Department) and the federal Awqaf authority's published UAE prayer timings,
            // attributed to the International Astronomical Center's criteria — the same base method
            // used across Kuwait, Qatar and Bahrain. IACAD's own site (iacad.gov.ae) blocks automated
            // fetching, so this could not be confirmed against the primary document directly; it is
            // NOT invented, but no public angle/interval formula fully reproduces any single
            // authority's actual table (multiple sources note a further, undocumented ~1–5 minute
            // local tuning on top) — hence the separate manual per-prayer offset feature. See README
            // §"Prayer time assumptions" for the full sourcing and the residual spot-check caveat.
            CalculationParameters(fajrAngle: 19.5, ishaInterval: 90)
        case .muslimWorldLeague:
            CalculationParameters(fajrAngle: 18, ishaAngle: 17)
        case .ummAlQura:
            CalculationParameters(fajrAngle: 18.5, ishaInterval: 90)
        case .egyptian:
            CalculationParameters(fajrAngle: 19.5, ishaAngle: 17.5)
        case .karachi:
            CalculationParameters(fajrAngle: 18, ishaAngle: 18)
        case .dubai:
            // Same 18.2°/18.2° angles as a bare custom configuration, plus the small fixed minute
            // adjustments (Sunrise −3, Dhuhr/Asr/Maghrib +3) that the widely-used open-source Adhan
            // library ships under its "Dubai" preset — the convention many UAE-market prayer apps are
            // built on. This is a documented, public algorithmic convention, not any one competitor's
            // proprietary data. See README §"Prayer time assumptions" for the residual caveat: spot-
            // check a few dates against Dubai's Awqaf-published calendar before shipping.
            CalculationParameters(
                fajrAngle: 18.2,
                ishaAngle: 18.2,
                methodAdjustments: [.sunrise: -3, .dhuhr: 3, .asr: 3, .maghrib: 3]
            )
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
