import SwiftUI

struct TrackingView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: TrackingViewModel

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: TrackingViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitLogRepository: dependencies.habitLogRepository
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.model.formattedDate)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)

                    Text("Daily Routine Check-In")
                        .font(AppTypography.title)
                        .foregroundStyle(AppColors.textPrimary)

                    if viewModel.model.unscheduledCount > 0 {
                        Text("\(viewModel.model.unscheduledCount) habit(s) not scheduled today")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.error)
                }

                if viewModel.model.scheduledItems.isEmpty {
                    EmptyStateView(
                        systemImage: "calendar.badge.checkmark",
                        title: "No Habits Scheduled Today",
                        message: "Only habits scheduled for today appear in daily check-in."
                    )
                } else {
                    LazyVStack(spacing: AppSpacing.sm) {
                        ForEach(viewModel.model.scheduledItems) { item in
                            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                HStack {
                                    CategoryBadge(category: item.habit.category)
                                    Spacer()
                                    Label("\(item.currentStreak)d streak", systemImage: "flame.fill")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.accent)
                                }

                                Text(item.habit.title)
                                    .font(AppTypography.headline)
                                    .foregroundStyle(AppColors.textPrimary)

                                StatusSelector(selectedStatus: item.status) { newStatus in
                                    Task {
                                        await viewModel.updateStatus(for: item.habit, to: newStatus)
                                    }
                                }
                            }
                            .habitFlowCard()
                        }
                    }
                }
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Daily Tracking")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.todayReferenceDate) { _, _ in viewModel.refresh() }
    }
}
