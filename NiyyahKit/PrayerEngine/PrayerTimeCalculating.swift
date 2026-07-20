import Foundation

/// Everything the engine needs to turn a date + location into times. Built by the app from the
/// user's stored `PrayerPreferences`; kept as one concrete, `Sendable` shape so the calculator has a
/// single input to reason about and tests can construct configurations directly.
public struct PrayerCalculationConfiguration: Equatable, Sendable {
    /// Which preset produced these parameters — retained for display and logging, not for the math.
    public var method: CalculationMethod
    /// The resolved numeric inputs. For `.custom`, callers substitute the user's own angles here.
    public var parameters: CalculationParameters
    public var madhhab: Madhhab
    public var highLatitudeRule: HighLatitudeRule
    /// Per-prayer manual correction in whole minutes (applied last). Lets a user match a trusted
    /// local timetable exactly — the transparency escape hatch.
    public var manualOffsets: [Prayer: Int]
    /// Observer elevation in metres (horizon dip). Small effect; defaults to 0 (sea level).
    public var elevation: Double

    public init(
        method: CalculationMethod,
        parameters: CalculationParameters? = nil,
        madhhab: Madhhab = .standard,
        highLatitudeRule: HighLatitudeRule = .middleOfNight,
        manualOffsets: [Prayer: Int] = [:],
        elevation: Double = 0
    ) {
        self.method = method
        self.parameters = parameters ?? method.parameters()
        self.madhhab = madhhab
        self.highLatitudeRule = highLatitudeRule
        self.manualOffsets = manualOffsets
        self.elevation = elevation
    }

    /// A sensible default for previews/first-launch: UAE (Dubai) — the primary launch market, and the
    /// method empirically verified against real published Dubai timings (see `CalculationMethod.dubai`).
    /// Unused by the live app today (`PrayerPreferences.init`'s own default is what's actually wired
    /// through `SettingsStore`), kept in sync for anyone consuming NiyyahKit directly.
    public static let `default` = PrayerCalculationConfiguration(method: .dubai)
}

/// The seam the whole app is built around. Anything that can turn (date, location, configuration,
/// time zone) into a `PrayerTimetable` can back Niyyah — the astronomical implementation below, a
/// fixture calculator in tests, or a future data source. Views and view-models depend only on this.
public protocol PrayerTimeCalculating: Sendable {
    func timetable(
        for date: Date,
        coordinates: Coordinates,
        configuration: PrayerCalculationConfiguration,
        timeZone: TimeZone
    ) -> PrayerTimetable
}

/// Reference-grade prayer-time computation using standard low-precision solar geometry. This is a
/// faithful Swift port of the widely-used PrayTimes algorithm (also the basis of the Aladhan API):
/// iterate the sun position to convergence, convert solar hour-angles to clock times, adjust for the
/// time zone, then apply high-latitude and manual corrections. See `Astronomy` for the solar math.
///
/// It is a pure, stateless `struct` — `Sendable`, safe to share across actors and to run inside the
/// widget process. It never reads "now" or the ambient time zone; both are passed in.
public struct AstronomicalPrayerCalculator: PrayerTimeCalculating {

    public init() {}

    /// One refinement iteration already lands sub-minute for prayer purposes; a second costs almost
    /// nothing and removes the last rounding wobble near the poles.
    private let iterations = 2

    private enum Direction { case beforeNoon, afterNoon } // ccw / cw in the reference algorithm

    public func timetable(
        for date: Date,
        coordinates: Coordinates,
        configuration config: PrayerCalculationConfiguration,
        timeZone: TimeZone
    ) -> PrayerTimetable {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dc = calendar.dateComponents([.year, .month, .day], from: date)
        let year = dc.year ?? 2000
        let month = dc.month ?? 1
        let day = dc.day ?? 1

        let lat = coordinates.latitude
        let lng = coordinates.longitude
        let elevation = max(0, config.elevation)
        // Actual UTC offset for THIS date at this zone — includes DST, so summer times are correct.
        let tzHours = Double(timeZone.secondsFromGMT(for: date)) / 3600.0
        // Julian day shifted by longitude so the 0h reference aligns before the tz offset is re-added.
        let jDate = Astronomy.julianDay(year: year, month: month, day: Double(day)) - lng / (15 * 24)

        let hours = computeHours(
            jDate: jDate, lat: lat, lng: lng, elevation: elevation, tzHours: tzHours, config: config
        )

        // Convert each wall-clock hour value into a concrete Date. Building via calendar arithmetic
        // from local midnight (rather than raw seconds) keeps DST-transition days correct and lets
        // values <0 or ≥24 (rare, high-latitude Isha) roll into the adjacent day cleanly.
        let midnight = calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? date
        func makeDate(_ h: Double) -> Date {
            guard h.isFinite else { return midnight } // polar undefined-time guard
            let minutes = Int((h * 60).rounded())
            return calendar.date(byAdding: .minute, value: minutes, to: midnight) ?? midnight
        }

        var times: [Prayer: Date] = [:]
        for prayer in Prayer.allCases {
            times[prayer] = makeDate(hours[prayer] ?? 0)
        }

        return PrayerTimetable(day: midnight, coordinates: coordinates, timeZone: timeZone, times: times)
    }

    // MARK: - Hour computation (values are wall-clock hours in the target time zone)

    private func computeHours(
        jDate: Double,
        lat: Double,
        lng: Double,
        elevation: Double,
        tzHours: Double,
        config: PrayerCalculationConfiguration
    ) -> [Prayer: Double] {
        let p = config.parameters
        // Standard horizon dip for sunrise/sunset: 0.833° (refraction + solar radius) plus elevation.
        let riseSetAngle = 0.833 + 0.0347 * sqrt(elevation)

        // Initial guesses (hours), refined by iteration.
        var fajr = 5.0, sunrise = 6.0, dhuhr = 12.0, asr = 13.0
        var sunset = 18.0, maghrib = 18.0, isha = 18.0

        for _ in 0..<iterations {
            fajr = sunAngleTime(angle: p.fajrAngle, portion: fajr / 24, jDate: jDate, lat: lat, direction: .beforeNoon)
            sunrise = sunAngleTime(angle: riseSetAngle, portion: sunrise / 24, jDate: jDate, lat: lat, direction: .beforeNoon)
            dhuhr = midDay(portion: dhuhr / 24, jDate: jDate)
            asr = asrTime(shadowFactor: config.madhhab.asrShadowFactor, portion: asr / 24, jDate: jDate, lat: lat)
            sunset = sunAngleTime(angle: riseSetAngle, portion: sunset / 24, jDate: jDate, lat: lat, direction: .afterNoon)
            if let maghribAngle = p.maghribAngle {
                maghrib = sunAngleTime(angle: maghribAngle, portion: maghrib / 24, jDate: jDate, lat: lat, direction: .afterNoon)
            } else {
                maghrib = sunset
            }
            if p.ishaInterval == 0 {
                isha = sunAngleTime(angle: p.ishaAngle, portion: isha / 24, jDate: jDate, lat: lat, direction: .afterNoon)
            } else {
                isha = maghrib + Double(p.ishaInterval) / 60 // provisional; re-applied after tz adjust
            }
        }

        // Convert from solar time to local clock time.
        let adjust = tzHours - lng / 15
        fajr += adjust; sunrise += adjust; dhuhr += adjust; asr += adjust
        sunset += adjust; maghrib += adjust; isha += adjust

        // High-latitude correction (no-op at normal latitudes; also rescues NaN angle times).
        let night = timeDiff(sunset, sunrise)
        fajr = adjustForHighLatitude(fajr, base: sunrise, angle: p.fajrAngle, night: night, direction: .beforeNoon, rule: config.highLatitudeRule)
        if let maghribAngle = p.maghribAngle {
            maghrib = adjustForHighLatitude(maghrib, base: sunset, angle: maghribAngle, night: night, direction: .afterNoon, rule: config.highLatitudeRule)
        }
        if p.ishaInterval == 0 {
            isha = adjustForHighLatitude(isha, base: sunset, angle: p.ishaAngle, night: night, direction: .afterNoon, rule: config.highLatitudeRule)
        } else {
            // Interval Isha is anchored to the (now tz-adjusted) Maghrib.
            isha = maghrib + Double(p.ishaInterval) / 60
        }

        // The method's own published minute adjustments (e.g. Dubai's UAE tuning) plus the user's own
        // manual offset, combined and applied last together.
        func offset(_ prayer: Prayer) -> Double {
            Double((config.manualOffsets[prayer] ?? 0) + (p.methodAdjustments[prayer] ?? 0)) / 60
        }

        return [
            .fajr: fajr + offset(.fajr),
            .sunrise: sunrise + offset(.sunrise),
            .dhuhr: dhuhr + offset(.dhuhr),
            .asr: asr + offset(.asr),
            .maghrib: maghrib + offset(.maghrib),
            .isha: isha + offset(.isha)
        ]
    }

    // MARK: - Solar hour-angle helpers

    private func midDay(portion: Double, jDate: Double) -> Double {
        let eqt = Astronomy.sunPosition(jDate + portion).equationOfTime
        return Astronomy.fixHour(12 - eqt)
    }

    /// Clock time (hours) at which the sun sits `angle` degrees below the horizon, before or after
    /// solar noon. Returns NaN when the sun never reaches that depression (handled downstream).
    private func sunAngleTime(angle: Double, portion: Double, jDate: Double, lat: Double, direction: Direction) -> Double {
        let decl = Astronomy.sunPosition(jDate + portion).declination
        let noon = midDay(portion: portion, jDate: jDate)
        let numerator = -Astronomy.dsin(angle) - Astronomy.dsin(decl) * Astronomy.dsin(lat)
        let denominator = Astronomy.dcos(decl) * Astronomy.dcos(lat)
        let t = (1.0 / 15.0) * Astronomy.darccos(numerator / denominator)
        return direction == .beforeNoon ? noon - t : noon + t
    }

    /// Asr begins when an object's shadow equals its noon shadow plus `shadowFactor` times its
    /// height. Convert that shadow ratio to a sun altitude, then to a clock time.
    private func asrTime(shadowFactor: Double, portion: Double, jDate: Double, lat: Double) -> Double {
        let decl = Astronomy.sunPosition(jDate + portion).declination
        let angle = -Astronomy.darccot(shadowFactor + Astronomy.dtan(abs(lat - decl)))
        return sunAngleTime(angle: angle, portion: portion, jDate: jDate, lat: lat, direction: .afterNoon)
    }

    private func timeDiff(_ a: Double, _ b: Double) -> Double { Astronomy.fixHour(b - a) }

    private func adjustForHighLatitude(_ time: Double, base: Double, angle: Double, night: Double, direction: Direction, rule: HighLatitudeRule) -> Double {
        let portion = nightPortion(angle: angle, night: night, rule: rule)
        let diff = direction == .beforeNoon ? timeDiff(time, base) : timeDiff(base, time)
        if time.isNaN || diff > portion {
            return base + (direction == .beforeNoon ? -portion : portion)
        }
        return time
    }

    private func nightPortion(angle: Double, night: Double, rule: HighLatitudeRule) -> Double {
        switch rule {
        case .middleOfNight: night / 2
        case .seventhOfNight: night / 7
        case .twilightAngle: (angle / 60) * night
        }
    }
}
