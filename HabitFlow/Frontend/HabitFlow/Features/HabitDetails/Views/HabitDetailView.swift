import SwiftUI
import Charts

struct HabitDetailView: View {
    let habitId: String
    let dependencies: AppDependencies

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: HabitDetailViewModel
    @State private var showEditSheet = false
    @State private var showDeleteConfirm = false
    @State private var showArchiveConfirm = false

    init(habitId: String, dependencies: AppDependencies) {
        self.habitId = habitId
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: HabitDetailViewModel(
                habitId: habitId,
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitRepository: dependencies.habitRepository,
                habitLogRepository: dependencies.habitLogRepository,
                notificationService: dependencies.notificationService
            )
        )
    }

    var body: some View {
        Group {
            if let model = viewModel.metricsModel {
                ScrollView {
                    VStack(spacing: AppSpacing.md) {
                        headerCard(model: model)

                        if model.isScheduledToday && !model.habit.isArchived {
                            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                                Text("Today's Check-in")
                                    .font(AppTypography.headline)
                                    .foregroundStyle(AppColors.textPrimary)

                                StatusSelector(selectedStatus: model.todayStatus) { status in
                                    Task {
                                        await viewModel.updateTodayStatus(to: status)
                                    }
                                }
                            }
                            .habitFlowCard()
                        } else if !model.habit.isArchived {
                            HStack(spacing: AppSpacing.xs) {
                                Image(systemName: "calendar.badge.minus")
                                    .foregroundStyle(AppColors.textSecondary)
                                Text("This habit is not scheduled for today.")
                                    .font(AppTypography.callout)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .habitFlowCard()
                        }

                        HabitMetricsCard(metrics: model.streakMetrics)

                        weeklyChartCard(points: model.weeklyChartPoints)

                        HabitHistoryCalendar(days: model.calendarDays)

                        historyListCard(entries: model.historyEntries)

                        if !model.habit.isArchived {
                            VStack(spacing: AppSpacing.sm) {
                                PrimaryButton(
                                    title: "Archive Habit",
                                    systemImage: "archivebox.fill",
                                    isLoading: viewModel.isPerformingAction,
                                    style: .secondary
                                ) {
                                    showArchiveConfirm = true
                                }

                                PrimaryButton(
                                    title: "Delete Permanently",
                                    systemImage: "trash.fill",
                                    isLoading: viewModel.isPerformingAction,
                                    style: .destructive
                                ) {
                                    showDeleteConfirm = true
                                }
                            }
                        }
                    }
                    .padding(AppSpacing.md)
                }
                .sheet(isPresented: $showEditSheet) {
                    EditHabitView(habit: model.habit, dependencies: dependencies)
                }
            } else {
                EmptyStateView(
                    systemImage: "tray",
                    title: "Habit Unavailable",
                    message: "This habit may have been deleted or is no longer available."
                )
                .padding(AppSpacing.md)
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Habit Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let habit = viewModel.metricsModel?.habit, !habit.isArchived {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") {
                        showEditSheet = true
                    }
                }
            }
        }
        .confirmationDialog("Archive Habit?", isPresented: $showArchiveConfirm, titleVisibility: .visible) {
            Button("Archive Habit") {
                Task {
                    if await viewModel.archiveHabit() {
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Archiving preserves all historical progress and removes this habit from active daily schedules.")
        }
        .confirmationDialog("Delete Habit Permanently?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Permanently", role: .destructive) {
                Task {
                    if await viewModel.deleteHabitPermanently() {
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the habit along with all completion logs, streaks, and schedule history. This action cannot be undone.")
        }
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.scheduleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.lifecycleHistoriesByHabitId) { _, _ in viewModel.refresh() }
        .onChange(of: appState.todayReferenceDate) { _, _ in viewModel.refresh() }
    }

    private func headerCard(model: HabitMetricsModel) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: model.habit.category.systemImage)
                    .font(.title2)
                    .foregroundStyle(AppColors.color(for: model.habit.category))
                    .frame(width: 48, height: 48)
                    .background(AppColors.color(for: model.habit.category).opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(model.habit.title)
                        .font(AppTypography.title)
                        .foregroundStyle(AppColors.textPrimary)

                    HStack(spacing: AppSpacing.xs) {
                        CategoryBadge(category: model.habit.category)
                        StatusBadge(status: model.todayStatus, isScheduled: model.isScheduledToday)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Label("Schedule: \(model.habit.frequencySummary)", systemImage: "repeat")
                Label("Started: \(DateHelper.displayDate(model.habit.startDate, timeZone: appState.activeUserTimeZone))", systemImage: "calendar")
                if let reminderText = model.habit.reminderTimeText {
                    Label("Reminder: \(reminderText)", systemImage: "bell.fill")
                } else {
                    Label("Reminders off", systemImage: "bell.slash")
                }
            }
            .font(AppTypography.callout)
            .foregroundStyle(AppColors.textSecondary)

            if !model.habit.notes.trimmed.isEmpty {
                Text("\"\(model.habit.notes.trimmed)\"")
                    .font(AppTypography.callout)
                    .italic()
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(AppSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppColors.secondaryCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
            }
        }
        .habitFlowCard()
    }

    private func weeklyChartCard(points: [DailyChartPoint]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Weekly Progress")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)

            Chart(points) { point in
                BarMark(
                    x: .value("Day", point.label),
                    y: .value("Completion", point.completionPercentage)
                )
                .foregroundStyle(point.completedCount > 0 ? AppColors.primary : AppColors.border)
                .cornerRadius(6)
            }
            .chartYScale(domain: 0...100)
            .frame(height: 160)
        }
        .habitFlowCard()
    }

    private func historyListCard(entries: [HabitHistoryEntry]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Completion History")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                if viewModel.hasMoreOlderLogs {
                    Button {
                        Task { await viewModel.loadOlderHistory() }
                    } label: {
                        if viewModel.isLoadingOlderLogs {
                            ProgressView()
                        } else {
                            Text("Load Older")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.secondary)
                        }
                    }
                }
            }

            if entries.isEmpty {
                Text("No scheduled history recorded yet.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(entries) { entry in
                        HabitHistoryRow(entry: entry)
                        if entry.id != entries.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
        .habitFlowCard()
    }
}
