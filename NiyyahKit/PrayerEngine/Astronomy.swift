import Foundation

/// Low-level solar geometry used by the prayer-time calculator. These are standard, well-published
/// formulas (the same ones used by the PrayTimes reference implementation and the Aladhan API):
/// low-precision sun position good to well under a minute for prayer-time purposes.
///
/// Everything here is pure and `Sendable` — no state, no dates-as-now, no time zones. The calculator
/// feeds it Julian days and gets back angles/hours, which keeps this layer trivially unit-testable.
enum Astronomy {

    // MARK: - Degree-based trig (the formulas are all authored in degrees)

    static func dsin(_ d: Double) -> Double { sin(d * .pi / 180) }
    static func dcos(_ d: Double) -> Double { cos(d * .pi / 180) }
    static func dtan(_ d: Double) -> Double { tan(d * .pi / 180) }
    static func darcsin(_ x: Double) -> Double { asin(x) * 180 / .pi }
    static func darccos(_ x: Double) -> Double { acos(x) * 180 / .pi }
    static func darctan2(_ y: Double, _ x: Double) -> Double { atan2(y, x) * 180 / .pi }
    /// arccot(x) = arctan(1/x); domain-safe for x == 0 (returns 90°).
    static func darccot(_ x: Double) -> Double { atan2(1, x) * 180 / .pi }

    /// Normalise an angle to [0, 360).
    static func fixAngle(_ a: Double) -> Double {
        let r = a.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }

    /// Normalise an hour value to [0, 24).
    static func fixHour(_ a: Double) -> Double {
        let r = a.truncatingRemainder(dividingBy: 24)
        return r < 0 ? r + 24 : r
    }

    // MARK: - Julian day

    /// Julian Day Number at 0h Universal Time for a civil (Gregorian) calendar date.
    static func julianDay(year: Int, month: Int, day: Double) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = floor(Double(y) / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * (Double(y) + 4716))
            + floor(30.6001 * (Double(m) + 1))
            + day + b - 1524.5
    }

    // MARK: - Sun position

    /// Sun declination (degrees) and the equation of time (hours) for a given Julian day. `jd` may
    /// carry a fractional day (the calculator adds the fraction of day of each computed time to
    /// refine the position — one or two iterations converge to sub-minute accuracy).
    static func sunPosition(_ jd: Double) -> (declination: Double, equationOfTime: Double) {
        let d = jd - 2451545.0                                  // days since J2000.0
        let g = fixAngle(357.529 + 0.98560028 * d)              // mean anomaly
        let q = fixAngle(280.459 + 0.98564736 * d)              // mean longitude
        let l = fixAngle(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g)) // ecliptic longitude
        let e = 23.439 - 0.00000036 * d                          // obliquity of the ecliptic
        let declination = darcsin(dsin(e) * dsin(l))
        var rightAscension = darctan2(dcos(e) * dsin(l), dcos(l)) / 15
        rightAscension = fixHour(rightAscension)
        let equationOfTime = q / 15 - rightAscension
        return (declination, equationOfTime)
    }
}
