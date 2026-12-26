import Foundation

/// Whether this copy of Rahmah is an internal build, and may therefore show diagnostics.
///
/// **Why this exists.** Two of the things that most need confirming on a device — that the adhan
/// plays in full and only once, and that an alarm fires at the instant it was scheduled for — can
/// otherwise only be observed by waiting for a prayer time to arrive. Fajr in particular cannot be
/// tested at a reasonable hour, which left the `AGENTS.md` (Athan playback) requirement unverified
/// for a week. The diagnostics screen behind this flag replaces the waiting with a countdown.
///
/// **Why a runtime check and not a compilation condition.** A `#if` would need a new entry in
/// `SWIFT_ACTIVE_COMPILATION_CONDITIONS`, and getting that wrong silently drops `DEBUG` from the
/// Debug configuration — a build setting that fails quietly is the wrong place to put a safety
/// gate. The receipt name is decided by Apple at distribution time: TestFlight and development
/// installs carry `sandboxReceipt`, an App Store install carries `receipt`.
///
/// **What this does not cover, stated rather than assumed.** App Review runs the submitted build
/// before it is released, and that copy also carries a sandbox receipt — so a reviewer sees the
/// diagnostics screen, and an earlier version of this comment was wrong to say the gate "closes
/// itself on the public build with nothing to remember". It closes for customers, not for Apple.
/// That is judged acceptable rather than overlooked: the screen is plainly labelled as internal
/// testing, it reaches nothing privileged, and its only effect is to schedule an alarm the
/// reviewer can cancel on the same screen. If that is ever judged too much, the gate to tighten is
/// this one function, and the cost of tightening it is that TestFlight testers lose the screen too
/// — which is the whole reason it is not simply `#if DEBUG`.
///
/// **What it is not.** Not a security boundary. It gates a testing convenience, nothing privileged,
/// and anyone able to inspect the binary could reach the screen anyway. It exists so a diagnostic
/// cannot be *shipped* by accident, not so it cannot be *found*.
enum InternalBuild {

    /// True in a debug build, a TestFlight build, and the simulator; false in an App Store install.
    static var isInternal: Bool {
        #if DEBUG
        return true
        #else
        // No receipt at all is treated as not internal. That happens on a store build whose
        // receipt has not been written yet, and the safe reading of "I cannot tell" is "do not
        // show the diagnostics".
        guard let receipt = Bundle.main.appStoreReceiptURL?.lastPathComponent else { return false }
        return receipt == "sandboxReceipt"
        #endif
    }
}
