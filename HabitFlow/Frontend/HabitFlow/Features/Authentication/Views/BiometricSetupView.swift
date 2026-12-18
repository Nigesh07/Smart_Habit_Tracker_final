import SwiftUI

struct BiometricSetupView: View {
    let userId: String
    let dependencies: AppDependencies
    let onFinished: (Bool) -> Void

    @StateObject private var viewModel: BiometricViewModel

    init(
        userId: String,
        dependencies: AppDependencies,
        onFinished: @escaping (Bool) -> Void
    ) {
        self.userId = userId
        self.dependencies = dependencies
        self.onFinished = onFinished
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

            Image(systemName: viewModel.state.capability.kind.systemImage)
                .font(.system(size: 64))
                .foregroundStyle(AppColors.primary)
                .padding(AppSpacing.xl)
                .background(AppColors.primary.opacity(0.12))
                .clipShape(Circle())

            VStack(spacing: AppSpacing.sm) {
                Text("Protect Your Routines")
                    .font(AppTypography.title)
                    .foregroundStyle(AppColors.textPrimary)

                Text("Enable \(viewModel.state.capability.kind.displayName) to lock HabitFlow automatically and keep your personal habits private.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, AppSpacing.md)

            if let errorMessage = viewModel.state.errorMessage {
                Text(errorMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.md)
            }

            Spacer()

            VStack(spacing: AppSpacing.sm) {
                PrimaryButton(
                    title: "Enable \(viewModel.state.capability.kind.displayName)",
                    systemImage: viewModel.state.capability.kind.systemImage,
                    isLoading: viewModel.state.isAuthenticating,
                    isDisabled: !viewModel.state.capability.isAvailable
                ) {
                    Task {
                        let enabled = await viewModel.enableBiometricProtection(for: userId)
                        if enabled {
                            onFinished(true)
                        }
                    }
                }

                PrimaryButton(
                    title: "Skip for Now",
                    style: .secondary
                ) {
                    onFinished(false)
                }
            }
            .padding(.bottom, AppSpacing.xl)
        }
        .padding(.horizontal, AppSpacing.lg)
        .background(AppColors.background.ignoresSafeArea())
        .onAppear {
            viewModel.refreshCapability()
        }
    }
}
