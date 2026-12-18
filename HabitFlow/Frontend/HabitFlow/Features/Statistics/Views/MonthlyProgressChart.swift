import SwiftUI
import Charts

struct MonthlyProgressChart: View {
    let points: [DailyChartPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionHeader(title: "30-Day Consistency Trend")

            if points.allSatisfy({ $0.scheduledCount == 0 }) {
                Text("No scheduled habits during the last 30 days.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                Chart(points) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Completion %", point.completionPercentage)
                    )
                    .foregroundStyle(AppColors.accent.opacity(0.20))

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Completion %", point.completionPercentage)
                    )
                    .foregroundStyle(AppColors.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
                .chartYScale(domain: 0...100)
                .frame(height: 190)
            }
        }
        .habitFlowCard()
    }
}
