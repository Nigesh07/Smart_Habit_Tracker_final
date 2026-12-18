import SwiftUI

struct ForgotPasswordView: View {
    let dependencies: AppDependencies
    let onDismiss: () -> Void

    @StateObject private var viewModel: ForgotPasswordViewModel

    init(dependencies: AppDependencies, onDismiss: @escaping () -> Void) {
        self.dependencies = dependencies
        self.onDismiss = onDismiss
        _viewModel = StateObject(
            wrappedValue: ForgotPasswordViewModel(authService: dependencies.authService)
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xl) {
                VStack(spacing: AppSpacing.sm) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(AppColors.primary)
                        .padding(AppSpacing.md)
                        .background(AppColors.primary.opacity(0.12))
                        .clipShape(Circle())

                    Text("Reset Password")
                        .font(AppTypography.title)
                        .foregroundStyle(AppColors.textPrimary)

                    Text("Enter your registered email address and we will send you a password reset link.")
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, AppSpacing.lg)

                VStack(spacing: AppSpacing.md) {
                    CustomTextField(
                        title: "Email Address",
                        placeholder: "you@example.com",
                        text: $viewModel.email,
                        systemImage: "envelope.fill",
                        keyboardType: .emailAddress,
                        textContentType: .emailAddress,
                        autocapitalization: .never,
                        errorMessage: viewModel.emailError
                    )

                    if let generalError = viewModel.generalError {
                        Text(generalError)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.error)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let confirmation = viewModel.confirmationMessage {
                        HStack(alignment: .top, spacing: AppSpacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(AppColors.success)
                            Text(confirmation)
                                .font(AppTypography.callout)
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        .padding(AppSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppColors.success.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
                    }

                    PrimaryButton(
                        title: "Send Reset Link",
                        systemImage: "paperplane.fill",
                        isLoading: viewModel.isLoading
                    ) {
                        hideKeyboard()
                        Task { await viewModel.sendResetLink() }
                    }

                    Button("Back to Login") {
                        onDismiss()
                    }
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.secondary)
                    .padding(.top, AppSpacing.xs)
                }
                .habitFlowCard(padding: AppSpacing.lg)
            }
            .padding(.horizontal, AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Forgot Password")
        .navigationBarTitleDisplayMode(.inline)
    }
}
