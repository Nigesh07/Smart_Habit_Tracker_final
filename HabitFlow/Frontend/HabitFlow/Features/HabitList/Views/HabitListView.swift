import SwiftUI

struct HabitListView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: HabitListViewModel
    @State private var showAddSheet = false
    @State private var habitPendingDelete: HabitModel?

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: HabitListViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitRepository: dependencies.habitRepository,
                habitLogRepository: dependencies.habitLogRepository,
                notificationService: dependencies.notificationService
            )
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HabitFilterView(
                selectedCategory: $viewModel.filter.selectedCategory,
                statusFilter: $viewModel.filter.statusFilter
            )
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.xs)

            if viewModel.isLoading && viewModel.items.isEmpty {
                LoadingView(message: "Loading your habits...")
            } else if let errorMessage = viewModel.errorMessage, viewModel.items.isEmpty {
                ErrorStateView(
                    title: "Unable to Load Habits",
                    message: errorMessage
                ) {
                    Task { await viewModel.refreshFromServer() }
                }
                .padding(AppSpacing.md)
                Spacer()
            } else if viewModel.items.isEmpty {
                ScrollView {
                    EmptyStateView(
                        systemImage: "checklist",
                        title: appState.activeHabits.isEmpty ? "No Active Habits" : "No Matching Habits",
                        message: appState.activeHabits.isEmpty
                            ? "Create your first habit to start building daily momentum."
                            : "Try clearing your search or adjusting your category and status filters.",
                        actionTitle: appState.activeHabits.isEmpty ? "Create Habit" : nil,
                        action: appState.activeHabits.isEmpty ? { showAddSheet = true } : nil
                    )
                    .padding(AppSpacing.md)
                }
                .refreshable {
                    await viewModel.refreshFromServer()
                }
            } else {
                List {
                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.error)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }

                    ForEach(viewModel.items) { item in
                        ZStack {
                            NavigationLink(value: AppRoute.habitDetail(habitId: item.habit.id)) {
                                EmptyView()
                            }
                            .opacity(0)

                            HabitCard(
                                habit: item.habit,
                                currentStreak: item.currentStreak,
                                todayStatus: item.todayStatus,
                                isScheduledToday: item.isScheduledToday,
                                onStatusChange: { newStatus in
                                    Task {
                                        await viewModel.updateTodayStatus(for: item.habit, to: newStatus)
                                    }
                                }
                            )
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            if item.isScheduledToday {
                                Button {
                                    let next: HabitStatus = item.todayStatus == .completed ? .pending : .completed
                                    Task {
                                        await viewModel.updateTodayStatus(for: item.habit, to: next)
                                    }
                                } label: {
                                    Label(
                                        item.todayStatus == .completed ? "Pending" : "Complete",
                                        systemImage: item.todayStatus == .completed ? "clock" : "checkmark"
                                    )
                                }
                                .tint(AppColors.success)
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                habitPendingDelete = item.habit
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button {
                                Task { await viewModel.archiveHabit(item.habit) }
                            } label: {
                                Label("Archive", systemImage: "archivebox")
                            }
                            .tint(AppColors.accent)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .refreshable {
                    await viewModel.refreshFromServer()
                }
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Habits")
        .searchable(text: $viewModel.filter.searchText, prompt: "Search habits by title")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HabitSortView(sortOption: $viewModel.filter.sortOption)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Add Habit")
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddHabitView(dependencies: dependencies)
        }
        .confirmationDialog(
            "Delete Habit Permanently?",
            isPresented: Binding(
                get: { habitPendingDelete != nil },
                set: { if !$0 { habitPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Permanently", role: .destructive) {
                if let target = habitPendingDelete {
                    habitPendingDelete = nil
                    Task { await viewModel.deleteHabitPermanently(target) }
                }
            }
            Button("Cancel", role: .cancel) {
                habitPendingDelete = nil
            }
        } message: {
            Text("All completion logs, streaks, and schedule history for this habit will be permanently deleted and cannot be recovered.")
        }
        .onAppear { viewModel.applyFilters() }
        .onChange(of: viewModel.filter) { _, _ in viewModel.applyFilters() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.applyFilters() }
        .onChange(of: appState.logsByHabitId) { _, _ in viewModel.applyFilters() }
        .onChange(of: appState.scheduleHistoriesByHabitId) { _, _ in viewModel.applyFilters() }
        .onChange(of: appState.todayReferenceDate) { _, _ in viewModel.applyFilters() }
    }
}
