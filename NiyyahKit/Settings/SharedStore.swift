import Foundation

/// Names the App Group both the app and the widget/App-Intent extensions belong to. On a signed
/// device build this is a genuinely shared container; on the simulator (unsigned CI/dev builds) each
/// process quietly falls back to its own suite, which is fine for building and testing.
public enum AppGroup {
    public static let identifier = "group.app.niyyah.shared"
}

/// Typed access to the shared `SharedPrayerContext`. The app writes it whenever settings or the
/// effective location change; the widget timeline provider and the "next prayer" App Intent read it.
///
/// `@unchecked Sendable` is justified: the only stored property is `UserDefaults`, which Apple
/// documents as thread-safe. Data is stored as a single JSON blob under one key so the `[Prayer:Int]`
/// offsets and `Set<Prayer>` encode cleanly regardless of plist key rules.
public struct SharedStore: @unchecked Sendable {
    private static let contextKey = "niyyah.sharedPrayerContext.v1"

    private let defaults: UserDefaults

    /// Inject a specific `UserDefaults` in tests; defaults to the App Group suite (or `.standard` if
    /// the group is unavailable, e.g. an unsigned simulator build).
    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: AppGroup.identifier) ?? .standard
    }

    public func readContext() -> SharedPrayerContext? {
        guard let data = defaults.data(forKey: Self.contextKey) else { return nil }
        return try? JSONDecoder().decode(SharedPrayerContext.self, from: data)
    }

    public func writeContext(_ context: SharedPrayerContext) {
        guard let data = try? JSONEncoder().encode(context) else { return }
        defaults.set(data, forKey: Self.contextKey)
    }

    /// Convenience for consumers that just want a usable context, never nil.
    public func contextOrDefault() -> SharedPrayerContext {
        readContext() ?? SharedPrayerContext()
    }
}
