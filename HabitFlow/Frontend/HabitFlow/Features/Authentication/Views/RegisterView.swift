import SwiftUI

struct RegisterView: View {
    let dependencies: AppDependencies
    let onNavigateToLogin: () -> Void

    @EnvironmentObject private var coordinator: AppCoordinator
    @StateObject private var viewModel: RegisterViewModel

    init(dependencies: AppDependencies, onNavigateToLogin: @escaping () -> Void) {
        self.dependencies = dependencies
        self.onNavigateToLogin = onNavigateToLogin
        _viewModel = StateObject(
            wrappedValue: RegisterViewModel(
                authService: dependencies.authService,
                userRepository: dependencies.userRepository,
                appState: dependencies.appState
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xl) {
                VStack(spacing: AppSpacing.sm) {
                    Image("HabitFlowLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)

                    Text("Create Account")
                        .font(AppTypography.title)
                        .foregroundStyle(AppColors.textPrimary)

                    Text("Build lasting routines with personalized tracking")
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, AppSpacing.md)

                VStack(spacing: AppSpacing.md) {
                    CustomTextField(
                        title: "Full Name",
                        placeholder: "Alex Morgan",
                        text: $viewModel.form.fullName,
                        systemImage: "person.fill",
                        textContentType: AppConfig.isUITesting ? .oneTimeCode : .name,
                        autocapitalization: .words,
                        errorMessage: viewModel.nameError
                    )

                    CustomTextField(
                        title: "Email Address",
                        placeholder: "you@example.com",
                        text: $viewModel.form.email,
                        systemImage: "envelope.fill",
                        keyboardType: .emailAddress,
                        textContentType: AppConfig.isUITesting ? .oneTimeCode : .emailAddress,
                        autocapitalization: .never,
                        errorMessage: viewModel.emailError
                    )

                    SecureInputField(
                        title: "Password",
                        placeholder: "At least 8 characters",
                        text: $viewModel.form.password,
                        textContentType: AppConfig.isUITesting ? .oneTimeCode : .newPassword,
                        errorMessage: viewModel.passwordError
                    )

                    SecureInputField(
                        title: "Confirm Password",
                        placeholder: "Re-enter your password",
                        text: $viewModel.form.confirmPassword,
                        textContentType: AppConfig.isUITesting ? .oneTimeCode : .newPassword,
                        errorMessage: viewModel.confirmPasswordError
                    )

                    if let generalError = viewModel.generalError {
                        ErrorBanner(message: generalError)
                    }

                    PrimaryButton(
                        title: "Create Account",
                        systemImage: "person.badge.plus",
                        isLoading: viewModel.isLoading
                    ) {
                        hideKeyboard()
                        Task {
                            await viewModel.register { uid in
                                coordinator.markRegistrationStarted(forUID: uid)
                            }
                        }
                    }
                    .padding(.top, AppSpacing.xs)
                }
                .habitFlowCard(padding: AppSpacing.lg)

                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)

                    Button("Sign In") {
                        onNavigateToLogin()
                    }
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.primary)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .padding(.bottom, AppSpacing.xl)
            }
            .padding(.horizontal, AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
    }
}
