import UIKit

/// A tiny wrapper over UIKit feedback generators, gated by a single user setting. The Qibla screen
/// leans on `align()` for the "you're facing the Qibla" confirmation; logging a prayer uses
/// `success()`. Kept `@MainActor` because feedback generators are UIKit and main-actor bound.
@MainActor
enum Haptics {
    /// Toggled from Settings; when false every call is a no-op.
    static var isEnabled = true

    static func light() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func soft() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// A crisp, single tap used the moment the compass aligns with the Qibla.
    static func align() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.9)
    }
}
