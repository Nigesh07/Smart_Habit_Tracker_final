import SwiftUI

struct RootView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var coordinator: AppCoordinator
    @State private var authPath: [AuthRoute] = []

    var body: some View {
        Group {
            switch coordinator.flow {
            case .splash:
                SplashView(
                    dependencies: dependencies,
                    configurationState: nil,
                    onRetryConfig: { coordinator.retryFirebaseConfiguration() }
                )

            case .firebaseConfigMissing(let state):
                SplashView(
                    dependencies: dependencies,
                    configurationState: state,
                    onRetryConfig: { coordinator.retryFirebaseConfiguration() }
                )

            case .auth:
                NavigationStack(path: $authPath) {
                    LoginView(
                        dependencies: dependencies,
                        onNavigateToRegister: { authPath.append(.register) },
                        onNavigateToForgotPassword: { authPath.append(.forgotPassword) }
                    )
                    .navigationDestination(for: AuthRoute.self) { route in
                        switch route {
                        case .register:
                            RegisterView(
                                dependencies: dependencies,
                                onNavigateToLogin: { authPath.removeAll() }
                            )
                        case .forgotPassword:
                            ForgotPasswordView(
                                dependencies: dependencies,
                                onDismiss: {
                                    if !authPath.isEmpty { authPath.removeLast() }
                                }
                            )
                        }
                    }
                }
                .onAppear {
                    authPath = []
                }

            case .biometricSetup(let userId):
                BiometricSetupView(
                    userId: userId,
                    dependencies: dependencies,
                    onFinished: { enabled in
                        coordinator.completeBiometricSetup(enabled: enabled, forUID: userId)
                    }
                )

            case .biometricLock(let userId):
                BiometricLockView(
                    userId: userId,
                    dependencies: dependencies,
                    onUnlocked: {
                        coordinator.unlockBiometricSession(forUID: userId)
                    },
                    onFallbackSignIn: {
                        Task {
                            await coordinator.fallbackToPasswordSignIn()
                        }
                    }
                )

            case .main:
                MainTabView(dependencies: dependencies)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: coordinator.flow)
    }
}
