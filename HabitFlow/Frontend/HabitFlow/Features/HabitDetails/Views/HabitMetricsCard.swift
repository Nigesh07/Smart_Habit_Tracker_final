import SwiftUI

struct HabitMetricsCard: View {
    let metrics: HabitStreakMetrics

    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                metricBox(
                    title: "Current Streak",
                    value: "\(metrics.currentStreak)d",
                    color: AppColors.accent
                )
                metricBox(
                    title: "Longest Streak",
                    value: "\(metrics.longestStreak)d",
                    color: AppColors.primary
                )
                metricBox(
                    title: "Completion",
                    value: "\(Int(metrics.overallCompletionRate.rounded()))%",
                    color: AppColors.secondary
                )
            }

            HStack(spacing: AppSpacing.sm) {
                metricBox(
                    title: "Completed",
                    value: "\(metrics.totalCompleted)",
                    color: AppColors.success
                )
                metricBox(
                    title: "Skipped",
                    value: "\(metrics.totalSkipped)",
                    color: AppColors.skipped
                )
                metricBox(
                    title: "Weekly / Monthly",
                    value: "\(Int(metrics.weeklyCompletionRate.rounded()))% / \(Int(metrics.monthlyCompletionRate.rounded()))%",
                    color: AppColors.primary
                )
            }
        }
    }

    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)

            Text(value)
                .font(AppTypography.headline)
                .foregroundStyle(color)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .habitFlowCard(padding: AppSpacing.sm)
    }
}
