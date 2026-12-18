import SwiftUI

@main
struct HabitFlowApp: App {
    @Environment(\.scenePhase) private var scenePhase

    private let dependencies: AppDependencies
    @StateObject private var appState: AppState
    @StateObject private var coordinator: AppCoordinator

    init() {
        let deps = AppDependencies.makeProduction()
        self.dependencies = deps
        _appState = StateObject(wrappedValue: deps.appState)
        _coordinator = StateObject(wrappedValue: AppCoordinator(dependencies: deps))
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
                .environmentObject(appState)
                .environmentObject(coordinator)
                .preferredColorScheme(appState.appearanceMode.colorScheme)
                .onAppear {
                    coordinator.start()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    coordinator.handleScenePhase(newPhase)
                }
        }
    }
}
