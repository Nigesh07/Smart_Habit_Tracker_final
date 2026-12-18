import Foundation

@MainActor
final class SplashViewModel: ObservableObject {
    @Published var statusMessage: String = "Preparing your routines..."
    @Published var configurationState: FirebaseConfigurationState?

    func updateConfigurationState(_ state: FirebaseConfigurationState?) {
        self.configurationState = state
        if let state, !state.isReady {
            statusMessage = "Firebase configuration required"
        } else {
            statusMessage = "Preparing your routines..."
        }
    }
}
