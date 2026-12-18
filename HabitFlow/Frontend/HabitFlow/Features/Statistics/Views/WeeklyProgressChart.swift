import SwiftUI
import Charts

struct WeeklyProgressChart: View {
    let points: [DailyChartPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionHeader(title: "Last 7 Days Completion")

            if points.allSatisfy({ $0.scheduledCount == 0 }) {
                Text("No scheduled habits during the last 7 days.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                Chart(points) { point in
                    BarMark(
                        x: .value("Day", point.label),
                        y: .value("Completion %", point.completionPercentage)
                    )
                    .foregroundStyle(AppColors.secondary)
                    .cornerRadius(6)
                }
                .chartYScale(domain: 0...100)
                .frame(height: 190)
            }
        }
        .habitFlowCard()
    }
}
