import SwiftUI

struct ErrorStateView: View {
    let title: String
    let message: String
    var retryTitle: String = "Try Again"
    var onRetry: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(AppColors.error)
                .padding(AppSpacing.md)
                .background(AppColors.error.opacity(0.1))
                .clipShape(Circle())

            VStack(spacing: AppSpacing.xs) {
                Text(title)
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if let onRetry {
                PrimaryButton(title: retryTitle, systemImage: "arrow.clockwise", action: onRetry)
                    .frame(maxWidth: 220)
            }
        }
        .padding(AppSpacing.xl)
        .frame(maxWidth: .infinity)
        .habitFlowCard()
    }
}
