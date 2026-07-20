import Foundation

/// The six daily time markers Niyyah tracks. Five are obligatory prayers (salah); `sunrise` is a
/// boundary marker shown on the timeline (end of Fajr's window) but is never logged or notified as a
/// prayer. Ordering follows the day, which `allCases` preserves.
public enum Prayer: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case fajr
    case sunrise
    case dhuhr
    case asr
    case maghrib
    case isha

    public var id: String { rawValue }

    /// Sunrise is a boundary, not a prayer — the rest are the five daily salah.
    public var isSalah: Bool { self != .sunrise }

    /// The five obligatory prayers, in order. Used by the logger and notification scheduler.
    public static let salah: [Prayer] = allCases.filter(\.isSalah)

    /// Stable key for localization lookup in the app/widget (e.g. "prayer.fajr"). Kept out of the
    /// engine's concern beyond providing the key — NiyyahKit does no UI localization itself.
    public var localizationKey: String { "prayer.\(rawValue)" }

    /// Plain English fallback name (also the base String Catalog key value).
    public var englishName: String {
        switch self {
        case .fajr: "Fajr"
        case .sunrise: "Sunrise"
        case .dhuhr: "Dhuhr"
        case .asr: "Asr"
        case .maghrib: "Maghrib"
        case .isha: "Isha"
        }
    }

    /// SF Symbol used consistently across Today, widgets and notifications for this marker.
    public var symbolName: String {
        switch self {
        case .fajr: "sunrise"
        case .sunrise: "sun.max"
        case .dhuhr: "sun.max.fill"
        case .asr: "sun.min"
        case .maghrib: "sunset.fill"
        case .isha: "moon.stars.fill"
        }
    }
}
