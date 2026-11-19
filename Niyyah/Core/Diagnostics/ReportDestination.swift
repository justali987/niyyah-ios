import Foundation
import UIKit

/// Where a problem report goes, and the few facts about the build that go with it.
enum ReportDestination {

    /// The inbox tester reports are addressed to.
    ///
    /// `nil` until a dedicated address exists, and that is a working state rather than a stub: with
    /// no address the report sheet offers only the share sheet, so the feature degrades to "the
    /// tester picks a channel" instead of opening a draft addressed to nobody.
    ///
    /// Deliberately not the contact address in `docs/PRIVACY-POLICY.md`. That is a personal mailbox,
    /// and this string ships inside the binary where anyone who unpacks the app can read it.
    static let address: String? = nil

    /// Identifies the app and the exact build, so a report can be matched to the commit it came
    /// from. `CFBundleVersion` is the one that matters — `MARKETING_VERSION` stays at 1.0 across
    /// many builds, and "it's broken in 1.0" names about thirty different binaries.
    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    static var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    /// The hardware identifier, `iPhone15,2` rather than "iPhone 14 Pro".
    ///
    /// The raw identifier on purpose: it is unambiguous, where marketing names are not, and it is
    /// the form every Apple technical note and crash report uses. It identifies a *model*, not a
    /// device — it is the same string on every unit of that model, so it carries nothing that could
    /// single out the person sending the report.
    static var deviceModel: String {
        var info = utsname()
        uname(&info)
        return withUnsafePointer(to: &info.machine) { pointer in
            String(cString: UnsafeRawPointer(pointer).assumingMemoryBound(to: CChar.self))
        }
    }

    static var systemVersion: String { UIDevice.current.systemVersion }

    /// Language and region, because a mirrored right-to-left layout and Arabic numerals are both
    /// driven by it and both have produced defects before.
    static var locale: String { Locale.current.identifier }
}
