import SwiftUI
import UIKit

struct HabitCard: View {
    let habit: HabitModel
    let currentStreak: Int
    let todayStatus: HabitStatus
    let isScheduledToday: Bool
    var onStatusChange: ((HabitStatus) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Image(systemName: habit.category.systemImage)
                    .font(.title3)
                    .foregroundStyle(AppColors.color(for: habit.category))
                    .frame(width: 42, height: 42)
                    .background(AppColors.color(for: habit.category).opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(habit.title)
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)

                    HStack(spacing: AppSpacing.xs) {
                        CategoryBadge(category: habit.category)
                        StatusBadge(status: todayStatus, isScheduled: isScheduledToday)
                    }
                }

                Spacer()

                if isScheduledToday, let onStatusChange {
                    Button {
                        let next: HabitStatus = todayStatus == .completed ? .pending : .completed
                        withAnimation(.easeInOut(duration: 0.2)) {
                            onStatusChange(next)
                        }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        Image(systemName: todayStatus == .completed ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(todayStatus == .completed ? AppColors.success : AppColors.textSecondary)
                            .frame(width: 44, height: 44)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(HabitFlowPressStyle())
                    .accessibilityLabel(todayStatus == .completed ? "Mark pending" : "Mark completed")
                }
            }

            Divider()

            HStack(spacing: AppSpacing.md) {
                Label(habit.frequencySummary, systemImage: "repeat")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)

                Label("\(currentStreak)d streak", systemImage: "flame.fill")
                    .font(AppTypography.caption)
                    .foregroundStyle(currentStreak > 0 ? AppColors.accent : AppColors.textSecondary)

                Spacer()

                if let reminderText = habit.reminderTimeText {
                    Label(reminderText, systemImage: "bell.fill")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.secondary)
                }
            }
        }
        .habitFlowCard()
    }
}
