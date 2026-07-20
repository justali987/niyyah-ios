import SwiftUI

/// Gates between onboarding and the main experience, and applies the app-wide appearance (locale,
/// forced RTL, colour scheme, accent). Keying the content on the selected language rebuilds the tree
/// when the user switches language in-app, so every `Text` re-resolves through the redirected bundle.
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        content
            .id(model.settings.language)
            .environment(\.locale, model.settings.locale)
            .modifier(ForcedLayoutDirection(direction: model.settings.forcedLayoutDirection))
            .preferredColorScheme(model.settings.resolvedColorScheme)
            .tint(NiyyahColor.accent)
    }

    @ViewBuilder
    private var content: some View {
        if model.settings.onboardingCompleted {
            MainTabView()
        } else {
            OnboardingView()
        }
    }
}

/// Applies a fixed layout direction only when the user explicitly chose Arabic or English; otherwise
/// leaves the environment untouched so the OS decides.
private struct ForcedLayoutDirection: ViewModifier {
    let direction: LayoutDirection?

    func body(content: Content) -> some View {
        if let direction {
            content.environment(\.layoutDirection, direction)
        } else {
            content
        }
    }
}
