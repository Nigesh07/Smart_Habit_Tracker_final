import SwiftUI

struct LoginView: View {
    let dependencies: AppDependencies
    let onNavigateToRegister: () -> Void
    let onNavigateToForgotPassword: () -> Void

    @StateObject private var viewModel: LoginViewModel

    init(
        dependencies: AppDependencies,
        onNavigateToRegister: @escaping () -> Void,
        onNavigateToForgotPassword: @escaping () -> Void
    ) {
        self.dependencies = dependencies
        self.onNavigateToRegister = onNavigateToRegister
        self.onNavigateToForgotPassword = onNavigateToForgotPassword
        _viewModel = StateObject(wrappedValue: LoginViewModel(authService: dependencies.authService))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xl) {
                VStack(spacing: AppSpacing.sm) {
                    Image("HabitFlowLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)

                    Text("Welcome Back")
                        .font(AppTypography.largeTitle)
                        .foregroundStyle(AppColors.textPrimary)

                    Text("Sign in to continue tracking your daily habits")
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, AppSpacing.xl)

                VStack(spacing: AppSpacing.md) {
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
                        placeholder: "Enter your password",
                        text: $viewModel.form.password,
                        textContentType: AppConfig.isUITesting ? .oneTimeCode : .password,
                        errorMessage: viewModel.passwordError
                    )

                    HStack {
                        Spacer()
                        Button("Forgot Password?") {
                            onNavigateToForgotPassword()
                        }
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.accent)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }

                    if let generalError = viewModel.generalError {
                        ErrorBanner(message: generalError)
                    }

                    PrimaryButton(
                        title: "Login",
                        systemImage: "arrow.right.circle.fill",
                        isLoading: viewModel.isLoading
                    ) {
                        hideKeyboard()
                        Task { await viewModel.login() }
                    }
                    .padding(.top, AppSpacing.xs)
                }
                .habitFlowCard(padding: AppSpacing.lg)

                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)

                    Button("Create Account") {
                        onNavigateToRegister()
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
        .navigationBarHidden(true)
    }
}
