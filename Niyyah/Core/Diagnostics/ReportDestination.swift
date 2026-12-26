import Foundation
import UIKit

/// Where a problem report goes, and the few facts about the build that go with it.
enum ReportDestination {

    /// The inbox tester reports are addressed to.
    ///
    /// **Interim.** This is the contact address already published in `docs/PRIVACY-POLICY.md`, used
    /// so the mail path works during internal testing rather than waiting on a dedicated inbox. Two
    /// consequences, both accepted knowingly by the owner and recorded here so they are not
    /// rediscovered later: tester reports land in a personal mailbox alongside everything else, and
    /// this string ships inside the binary where anyone who unpacks the app can read it. The second
    /// matters less than it would otherwise, because the same address is already published in the
    /// privacy policy — this exposes nothing that is not public already.
    ///
    /// **Decided 2 December 2026: this address ships to the public too.** Asked before the first
    /// public release whether to move to a dedicated mailbox, the owner chose to keep this one. The
    /// earlier instruction here was to replace it before going public, and that instruction is now
    /// withdrawn rather than left to contradict the decision. What changes at launch is the volume
    /// and the senders: the mailbox stops being a handful of known testers and becomes whoever
    /// downloads the app. Nothing new is exposed by it — the same address is already published in
    /// `docs/PRIVACY-POLICY.md` and on the live support page.
    ///
    /// `Optional` rather than a plain `String` because `nil` is a working state, not a stub: with no
    /// address the report sheet offers only the share sheet, so the feature degrades to "the tester
    /// picks a channel" instead of opening a draft addressed to nobody.
    static let address: String? = "justali987@gmail.com"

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

    /// `@MainActor` because `UIDevice.current` is. Both call sites are SwiftUI views assembling a
    /// `Context` on the main actor already, so this costs nothing and closes a warning that Swift 6
    /// language mode turns into an error.
    @MainActor
    static var systemVersion: String { UIDevice.current.systemVersion }

    /// Language and region, because a mirrored right-to-left layout and Arabic numerals are both
    /// driven by it and both have produced defects before.
    static var locale: String { Locale.current.identifier }
}
