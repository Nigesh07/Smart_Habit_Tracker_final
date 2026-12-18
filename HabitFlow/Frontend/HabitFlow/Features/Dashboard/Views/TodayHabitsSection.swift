import SwiftUI

struct TodayHabitsSection: View {
    let items: [TodayHabitItem]
    let onStatusChange: (HabitModel, HabitStatus) -> Void
    let onAddHabit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Today's Routine")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                NavigationLink(value: AppRoute.dailyTracking(habitId: nil)) {
                    Text("Check-in View")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.secondary)
                }
            }

            if items.isEmpty {
                EmptyStateView(
                    systemImage: "sun.max.fill",
                    title: "Nothing Scheduled Today",
                    message: "Create a daily or custom habit to start building your routine.",
                    actionTitle: "Add New Habit",
                    action: onAddHabit
                )
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(items) { item in
                        NavigationLink(value: AppRoute.habitDetail(habitId: item.habit.id)) {
                            HabitCard(
                                habit: item.habit,
                                currentStreak: item.currentStreak,
                                todayStatus: item.status,
                                isScheduledToday: true,
                                onStatusChange: { newStatus in
                                    onStatusChange(item.habit, newStatus)
                                }
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
