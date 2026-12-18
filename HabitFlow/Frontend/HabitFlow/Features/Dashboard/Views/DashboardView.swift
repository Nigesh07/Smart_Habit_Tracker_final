import SwiftUI

struct DashboardView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: DashboardViewModel
    @State private var showAddHabitSheet = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: DashboardViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitLogRepository: dependencies.habitLogRepository
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                GreetingHeader(
                    greeting: viewModel.model.greeting,
                    userName: viewModel.model.userName,
                    formattedDate: viewModel.model.formattedDate,
                    syncStatus: appState.syncStatus
                )

                DailyProgressCard(model: viewModel.model)

                WeeklyCompletionCard(
                    percentage: viewModel.model.weeklyCompletionPercentage,
                    completedCount: viewModel.model.weeklyCompletedCount,
                    scheduledCount: viewModel.model.weeklyScheduledCount,
                    dailyValues: viewModel.model.weeklyCompletionValues,
                    dayLabels: viewModel.model.weeklyDayLabels
                )

                DashboardStatsCard(
                    totalScheduledToday: viewModel.model.totalScheduledToday,
                    currentStreakDays: viewModel.model.currentStreakDays,
                    longestStreak: viewModel.model.longestStreak
                )

                if let errorMessage = viewModel.errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                TodayHabitsSection(
                    items: viewModel.model.todayHabits,
                    onStatusChange: { habit, status in
                        Task {
                            await viewModel.updateTodayStatus(for: habit, to: status)
                        }
                    },
                    onAddHabit: {
                        showAddHabitSheet = true
                    }
                )
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddHabitSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Add New Habit")
            }
        }
        .sheet(isPresented: $showAddHabitSheet) {
            AddHabitView(dependencies: dependencies)
        }
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.currentUser) { _, _ in viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.scheduleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.lifecycleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.todayReferenceDate) { _, _ in viewModel.refresh() }
    }
}
