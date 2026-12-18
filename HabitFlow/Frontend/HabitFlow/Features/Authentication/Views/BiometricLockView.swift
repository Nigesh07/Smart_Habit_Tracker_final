import SwiftUI

struct BiometricLockView: View {
    let userId: String
    let dependencies: AppDependencies
    let onUnlocked: () -> Void
    let onFallbackSignIn: () -> Void

    @StateObject private var viewModel: BiometricViewModel
    @State private var didAttemptAutoUnlock = false

    init(
        userId: String,
        dependencies: AppDependencies,
        onUnlocked: @escaping () -> Void,
        onFallbackSignIn: @escaping () -> Void
    ) {
        self.userId = userId
        self.dependencies = dependencies
        self.onUnlocked = onUnlocked
        self.onFallbackSignIn = onFallbackSignIn
        _viewModel = StateObject(
            wrappedValue: BiometricViewModel(
                biometricService: dependencies.biometricService,
                keychainService: dependencies.keychainService
            )
        )
    }

    var body: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()

            Image("HabitFlowLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)

            VStack(spacing: AppSpacing.xs) {
                Text("HabitFlow Locked")
                    .font(AppTypography.title)
                    .foregroundStyle(AppColors.textPrimary)

                Text("Verify your identity to access your private habit tracker.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if let errorMessage = viewModel.state.errorMessage {
                Text(errorMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.md)
            }

            Spacer()

            VStack(spacing: AppSpacing.sm) {
                if viewModel.state.capability.isAvailable && !viewModel.state.isLockedOut {
                    PrimaryButton(
                        title: "Unlock with \(viewModel.state.capability.kind.displayName)",
                        systemImage: viewModel.state.capability.kind.systemImage,
                        isLoading: viewModel.state.isAuthenticating
                    ) {
                        Task {
                            if await viewModel.unlock(for: userId, allowPasscodeFallback: false) {
                                onUnlocked()
                            }
                        }
                    }
                }

                if viewModel.state.capability.isPasscodeAvailable {
                    PrimaryButton(
                        title: "Use Device Passcode",
                        systemImage: "lock.open.fill",
                        isLoading: viewModel.state.isAuthenticating,
                        style: .secondary
                    ) {
                        Task {
                            if await viewModel.unlock(for: userId, allowPasscodeFallback: true) {
                                onUnlocked()
                            }
                        }
                    }
                }

                Button("Sign in with Email & Password") {
                    onFallbackSignIn()
                }
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.secondary)
                .padding(.top, AppSpacing.xs)
            }
            .padding(.bottom, AppSpacing.xl)
        }
        .padding(.horizontal, AppSpacing.lg)
        .background(AppColors.background.ignoresSafeArea())
        .task {
            guard !didAttemptAutoUnlock else { return }
            didAttemptAutoUnlock = true
            viewModel.refreshCapability()
            if viewModel.state.capability.isAvailable {
                if await viewModel.unlock(for: userId, allowPasscodeFallback: false) {
                    onUnlocked()
                }
            }
        }
    }
}
