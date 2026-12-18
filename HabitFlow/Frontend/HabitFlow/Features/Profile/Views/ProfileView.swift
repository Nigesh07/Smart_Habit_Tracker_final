import SwiftUI

struct ProfileView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var coordinator: AppCoordinator
    @StateObject private var viewModel: ProfileViewModel
    @State private var showLogoutConfirm = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: ProfileViewModel(
                appState: dependencies.appState,
                statisticsService: dependencies.statisticsService
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                profileHeaderCard

                statsRow

                VStack(spacing: 0) {
                    NavigationLink(value: AppRoute.editProfile) {
                        menuRow(title: "Edit Profile Name", systemImage: "person.text.rectangle", tint: AppColors.primary)
                    }

                    Divider()

                    NavigationLink(value: AppRoute.archivedHabits) {
                        menuRow(
                            title: "Archived Habits (\(appState.archivedHabits.count))",
                            systemImage: "archivebox.fill",
                            tint: AppColors.accent
                        )
                    }

                    Divider()

                    NavigationLink(value: AppRoute.settings) {
                        menuRow(title: "Settings & Security", systemImage: "gearshape.fill", tint: AppColors.secondary)
                    }
                }
                .habitFlowCard(padding: 0)

                PrimaryButton(
                    title: "Logout",
                    systemImage: "rectangle.portrait.and.arrow.right",
                    style: .destructive
                ) {
                    showLogoutConfirm = true
                }
                .padding(.top, AppSpacing.sm)
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Profile")
        .confirmationDialog("Logout of HabitFlow?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button("Logout", role: .destructive) {
                Task {
                    await coordinator.signOut()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your data stays safely synced in your account. You will need to sign in again to access your habits.")
        }
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.currentUser) { _, _ in viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.refresh() }
    }

    private var profileHeaderCard: some View {
        VStack(spacing: AppSpacing.sm) {
            Text(viewModel.summary.initials)
                .font(AppTypography.title)
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(AppTheme.primaryGradient)
                .clipShape(Circle())

            VStack(spacing: 4) {
                Text(viewModel.summary.fullName)
                    .font(AppTypography.title)
                    .foregroundStyle(AppColors.textPrimary)

                Text(viewModel.summary.email)
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)

                Text("Member since \(viewModel.summary.memberSinceText)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .habitFlowCard(padding: AppSpacing.lg)
    }

    private var statsRow: some View {
        HStack(spacing: AppSpacing.sm) {
            StreakCard(
                title: "Active Habits",
                value: "\(viewModel.summary.totalActiveHabits)",
                subtitle: "Tracking",
                systemImage: "checklist",
                tintColor: AppColors.primary
            )
            StreakCard(
                title: "Completed",
                value: "\(viewModel.summary.totalCompletedOccurrences)",
                subtitle: "Total",
                systemImage: "checkmark.seal.fill",
                tintColor: AppColors.secondary
            )
            StreakCard(
                title: "Best Streak",
                value: "\(viewModel.summary.longestStreak)d",
                subtitle: "Record",
                systemImage: "flame.fill",
                tintColor: AppColors.accent
            )
        }
    }

    private func menuRow(title: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: systemImage)
                .font(.body)
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            Text(title)
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textPrimary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppColors.textSecondary)
        }
        .padding(AppSpacing.md)
        .contentShape(Rectangle())
    }
}
