import Foundation
import ObjectiveC

/// Lets the in-app Language setting switch the whole UI immediately, without relaunching. Standard
/// technique: swap `Bundle.main`'s class for one that redirects `localizedString(forKey:…)` to the
/// chosen `.lproj`. Every SwiftUI `Text("key")` ultimately calls that method, so one swizzle flips
/// the entire app. When the language is `system` we clear the override and fall back to normal
/// device-language resolution.
///
/// `nonisolated(unsafe)` on the associated-object key is the sanctioned Swift 6 escape hatch: the key
/// is only ever a stable address for `objc_setAssociatedObject`, never actually read/written as data,
/// and `setLanguage` is only called from the main actor.
nonisolated(unsafe) private var associatedLanguageKey: UInt8 = 0

private final class LanguageRedirectingBundle: Bundle, @unchecked Sendable {
    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        guard
            let path = objc_getAssociatedObject(self, &associatedLanguageKey) as? String,
            let bundle = Bundle(path: path)
        else {
            return super.localizedString(forKey: key, value: value, table: tableName)
        }
        return bundle.localizedString(forKey: key, value: value, table: tableName)
    }
}

extension Bundle {
    /// Installs the redirecting subclass onto `Bundle.main` exactly once.
    private static let installRedirect: Void = {
        object_setClass(Bundle.main, LanguageRedirectingBundle.self)
    }()

    /// Point `Bundle.main` at the given language's `.lproj`, or clear the override when nil.
    @MainActor
    static func setAppLanguage(_ languageCode: String?) {
        _ = installRedirect
        let path = languageCode.flatMap { Bundle.main.path(forResource: $0, ofType: "lproj") }
        objc_setAssociatedObject(Bundle.main, &associatedLanguageKey, path, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}
