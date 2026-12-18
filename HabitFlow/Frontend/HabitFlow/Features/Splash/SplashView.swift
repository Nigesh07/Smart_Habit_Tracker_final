import SwiftUI

struct SplashView: View {
    let dependencies: AppDependencies
    let configurationState: FirebaseConfigurationState?
    let onRetryConfig: () -> Void

    @StateObject private var viewModel = SplashViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var logoVisible = false

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.xl) {
                Spacer()

                Image("HabitFlowLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .shadow(color: AppColors.primary.opacity(0.18), radius: 14, x: 0, y: 6)
                    .scaleEffect(reduceMotion || logoVisible ? 1 : 0.92)
                    .opacity(reduceMotion || logoVisible ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.78),
                        value: logoVisible
                    )

                VStack(spacing: AppSpacing.xs) {
                    Text(AppConfig.appName)
                        .font(AppTypography.largeTitle)
                        .foregroundStyle(AppColors.textPrimary)

                    Text(AppConfig.appTagline)
                        .font(AppTypography.callout)
                        .foregroundStyle(AppColors.textSecondary)
                }

                if let state = configurationState, !state.isReady {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Label("Firebase Setup Required", systemImage: "wrench.and.screwdriver.fill")
                            .font(AppTypography.headline)
                            .foregroundStyle(AppColors.accent)

                        Text(state.userMessage)
                            .font(AppTypography.callout)
                            .foregroundStyle(AppColors.textSecondary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Quick Setup Steps:")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textPrimary)
                            Text("1. Create a Firebase project named HabitFlow.")
                            Text("2. Register an iOS app with bundle ID \(AppConfig.bundleIdentifier).")
                            Text("3. Download GoogleService-Info.plist and place it in Frontend/HabitFlow/Resources/.")
                            Text("4. Enable Email/Password Auth and Cloud Firestore.")
                        }
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)

                        PrimaryButton(
                            title: "Check Configuration Again",
                            systemImage: "arrow.clockwise",
                            action: onRetryConfig
                        )
                        .padding(.top, AppSpacing.xs)
                    }
                    .habitFlowCard()
                    .padding(.horizontal, AppSpacing.lg)
                } else {
                    VStack(spacing: AppSpacing.sm) {
                        ProgressView()
                            .tint(AppColors.primary)
                        Text(viewModel.statusMessage)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }

                Spacer()
            }
            .padding(AppSpacing.md)
        }
        .onAppear {
            viewModel.updateConfigurationState(configurationState)
            logoVisible = true
        }
    }
}
