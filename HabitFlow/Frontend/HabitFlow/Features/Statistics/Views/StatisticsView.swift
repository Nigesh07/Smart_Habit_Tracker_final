import SwiftUI

struct StatisticsView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: StatisticsViewModel

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: StatisticsViewModel(
                appState: dependencies.appState,
                statisticsService: dependencies.statisticsService
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                if !viewModel.model.hasHabits {
                    EmptyStateView(
                        systemImage: "chart.bar.xaxis",
                        title: "No Statistics Yet",
                        message: "Start tracking habits to unlock weekly trends, streaks, and category insights."
                    )
                } else {
                    Picker("Period", selection: $viewModel.selectedPeriod) {
                        ForEach(StatisticsPeriod.allCases) { period in
                            Text(period.displayName).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)

                    if viewModel.selectedPeriod == .weekly {
                        WeeklyProgressChart(points: viewModel.model.stats.weeklyChartPoints)
                    } else {
                        MonthlyProgressChart(points: viewModel.model.stats.monthlyChartPoints)
                    }

                    summaryGrid

                    statusBreakdownCard

                    if let consistent = viewModel.model.stats.mostConsistentHabit {
                        mostConsistentCard(consistent)
                    }

                    CategoryDistributionChart(items: viewModel.model.stats.categoryDistribution)
                }
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Insights")
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.scheduleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.lifecycleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.todayReferenceDate) { _, _ in viewModel.refresh() }
    }

    private var summaryGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 104), spacing: AppSpacing.xs, alignment: .top)],
            spacing: AppSpacing.xs
        ) {
            StreakCard(
                title: "Overall Rate",
                value: "\(Int(viewModel.model.stats.overallCompletionPercentage.rounded()))%",
                subtitle: "Scheduled",
                systemImage: "chart.pie.fill",
                tintColor: AppColors.primary
            )
            StreakCard(
                title: "Current Streak",
                value: "\(viewModel.model.stats.currentStreakDays)d",
                subtitle: "In a row",
                systemImage: "flame.fill",
                tintColor: AppColors.accent
            )
            StreakCard(
                title: "Longest Streak",
                value: "\(viewModel.model.stats.longestStreak)d",
                subtitle: "All-time",
                systemImage: "trophy.fill",
                tintColor: AppColors.secondary
            )
        }
    }

    private var statusBreakdownCard: some View {
        HStack(spacing: AppSpacing.sm) {
            breakdownItem(
                title: "Completed",
                value: viewModel.model.stats.totalCompletedOccurrences,
                color: AppColors.success
            )
            breakdownItem(
                title: "Pending Today",
                value: viewModel.model.stats.totalPendingToday,
                color: AppColors.pending
            )
            breakdownItem(
                title: "Skipped",
                value: viewModel.model.stats.totalSkippedOccurrences,
                color: AppColors.skipped
            )
        }
        .habitFlowCard()
    }

    private func breakdownItem(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(AppTypography.title)
                .foregroundStyle(color)
            Text(title)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func mostConsistentCard(_ item: HabitConsistencyItem) -> some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: "star.circle.fill")
                .font(.system(size: 36))
                .foregroundStyle(AppColors.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text("Most Consistent Habit")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)

                Text(item.habit.title)
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)

                Text("\(Int(item.metrics.overallCompletionRate.rounded()))% completion • \(item.metrics.totalCompleted) check-ins")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.primary)
            }
            Spacer()
        }
        .habitFlowCard()
    }
}
