import Foundation

/// The direction and great-circle distance to the Kaaba from a given position.
public struct QiblaDirection: Equatable, Sendable {
    /// Initial great-circle bearing to Makkah, degrees clockwise from **true** north, 0…360.
    public let bearing: Double
    /// Great-circle distance to Makkah in metres.
    public let distanceMeters: Double

    public var distanceKilometers: Double { distanceMeters / 1000 }
}

/// Pure Qibla math: the initial great-circle bearing from an observer to the Kaaba, plus the
/// distance. Bearing is measured from **true** north, so the compass layer must convert the device's
/// magnetic heading to true north (Core Location's `trueHeading`) before comparing.
///
/// Stateless and `Sendable`; shared by the Qibla screen, the Qibla widget, and the unit tests.
public enum QiblaCalculator {

    private static let earthRadiusMeters = 6_371_000.0

    public static func direction(from coordinates: Coordinates) -> QiblaDirection {
        QiblaDirection(
            bearing: bearing(from: coordinates),
            distanceMeters: distanceMeters(from: coordinates)
        )
    }

    /// Initial bearing to Makkah using the standard forward-azimuth formula.
    public static func bearing(from coordinates: Coordinates) -> Double {
        let phiUser = radians(coordinates.latitude)
        let phiKaaba = radians(Coordinates.makkah.latitude)
        let deltaLon = radians(Coordinates.makkah.longitude - coordinates.longitude)

        let y = sin(deltaLon)
        let x = cos(phiUser) * tan(phiKaaba) - sin(phiUser) * cos(deltaLon)
        let theta = atan2(y, x)
        return normalizeDegrees(degrees(theta))
    }

    /// Great-circle distance to Makkah (haversine).
    public static func distanceMeters(from coordinates: Coordinates) -> Double {
        let phi1 = radians(coordinates.latitude)
        let phi2 = radians(Coordinates.makkah.latitude)
        let dPhi = radians(Coordinates.makkah.latitude - coordinates.latitude)
        let dLambda = radians(Coordinates.makkah.longitude - coordinates.longitude)

        let a = sin(dPhi / 2) * sin(dPhi / 2)
            + cos(phi1) * cos(phi2) * sin(dLambda / 2) * sin(dLambda / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusMeters * c
    }

    // MARK: - Small helpers

    private static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
    private static func normalizeDegrees(_ value: Double) -> Double {
        let r = value.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }
}
