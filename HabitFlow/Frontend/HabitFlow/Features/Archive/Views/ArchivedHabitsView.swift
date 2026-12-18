import SwiftUI

struct ArchivedHabitsView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: ArchivedHabitsViewModel
    @State private var habitToDelete: HabitModel?

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: ArchivedHabitsViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitRepository: dependencies.habitRepository,
                notificationService: dependencies.notificationService
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.error)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if viewModel.archivedHabits.isEmpty {
                    EmptyStateView(
                        systemImage: "archivebox",
                        title: "No Archived Habits",
                        message: "Habits you archive are safely stored here with all of their history."
                    )
                } else {
                    LazyVStack(spacing: AppSpacing.sm) {
                        ForEach(viewModel.archivedHabits) { habit in
                            archivedCard(habit)
                        }
                    }
                }
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Archived Habits")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Delete Habit Permanently?",
            isPresented: Binding(
                get: { habitToDelete != nil },
                set: { if !$0 { habitToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Permanently", role: .destructive) {
                if let target = habitToDelete {
                    habitToDelete = nil
                    Task { await viewModel.deletePermanently(target) }
                }
            }
            Button("Cancel", role: .cancel) {
                habitToDelete = nil
            }
        } message: {
            Text("All completion logs, streaks, and schedule history for this habit will be permanently deleted.")
        }
        .onAppear { viewModel.refresh() }
        .onChange(of: appState.allHabits) { _, _ in viewModel.refresh() }
    }

    private func archivedCard(_ habit: HabitModel) -> some View {
        let isBusy = viewModel.busyHabitIds.contains(habit.id)
        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                CategoryBadge(category: habit.category)
                Spacer()
                if let archivedAt = habit.archivedAt {
                    Text("Archived \(DateHelper.shortDate(archivedAt))")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }

            Text(habit.title)
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)

            HStack(spacing: AppSpacing.sm) {
                PrimaryButton(
                    title: "Restore",
                    systemImage: "arrow.uturn.backward",
                    isLoading: isBusy,
                    style: .secondary
                ) {
                    Task { await viewModel.restoreHabit(habit) }
                }

                PrimaryButton(
                    title: "Delete",
                    systemImage: "trash",
                    isLoading: isBusy,
                    style: .destructive
                ) {
                    habitToDelete = habit
                }
            }
        }
        .habitFlowCard()
    }
}
