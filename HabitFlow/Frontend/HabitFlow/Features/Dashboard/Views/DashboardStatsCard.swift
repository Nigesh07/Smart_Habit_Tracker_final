import SwiftUI

struct DashboardStatsCard: View {
    let totalScheduledToday: Int
    let currentStreakDays: Int
    let longestStreak: Int

    private let columns = [
        GridItem(.adaptive(minimum: 104), spacing: AppSpacing.xs, alignment: .top)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: AppSpacing.xs) {
            StreakCard(
                title: "Scheduled",
                value: "\(totalScheduledToday)",
                subtitle: "Today",
                systemImage: "calendar.badge.checkmark",
                tintColor: AppColors.sageText
            )

            StreakCard(
                title: "Current Streak",
                value: "\(currentStreakDays)d",
                subtitle: "In a row",
                systemImage: "flame.fill",
                tintColor: AppColors.accent
            )

            StreakCard(
                title: "Best Streak",
                value: "\(longestStreak)d",
                subtitle: "Record",
                systemImage: "trophy.fill",
                tintColor: AppColors.primary
            )
        }
    }
}
