import SwiftUI
import SwiftData

@main
struct NiyyahApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer

    init() {
        container = Self.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .modelContainer(container)
                .task { await model.bootstrap(context: container.mainContext) }
                .onOpenURL { model.handleURL($0) }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task { await model.onForeground() }
                    }
                }
        }
    }

    /// Prefers an App Group-backed SwiftData store (shareable with extensions on a signed build), and
    /// degrades gracefully so the app always launches even without the entitlement (unsigned
    /// simulator/CI build) — the store just becomes local, then in-memory as a last resort.
    ///
    /// Note: unlike most SwiftData failures, `ModelConfiguration(groupContainer:)` does NOT throw a
    /// catchable error when the App Group entitlement/container can't be resolved — it hits a hard
    /// `fatalError` inside SwiftData itself, which `try?` cannot intercept. So the group container's
    /// availability must be checked with `FileManager` *before* ever constructing that configuration.
    private static func makeContainer() -> ModelContainer {
        let schema = Schema([PrayerLog.self, ReflectionEntry.self])

        let groupIsAvailable = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.identifier) != nil

        if groupIsAvailable,
           let container = try? ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.identifier))
           ) {
            return container
        }
        if let container = try? ModelContainer(for: schema) {
            return container
        }
        return try! ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        )
    }
}
