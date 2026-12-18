import SwiftUI

struct WeeklyCompletionCard: View {
    let percentage: Double
    let completedCount: Int
    let scheduledCount: Int
    let dailyValues: [Double]
    let dayLabels: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                    Text("This Week")
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.textPrimary)
                    Text("\(completedCount) of \(scheduledCount) scheduled check-ins")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Text("\(Int(percentage.rounded()))%")
                    .font(AppTypography.title)
                    .foregroundStyle(AppColors.primary)
                    .accessibilityLabel("Weekly completion, \(Int(percentage.rounded())) percent")
            }

            HStack(alignment: .bottom, spacing: AppSpacing.xs) {
                ForEach(Array(dailyValues.enumerated()), id: \.offset) { index, value in
                    VStack(spacing: 6) {
                        Capsule()
                            .fill(value > 0 ? AppColors.accent : AppColors.secondaryCardBackground)
                            .frame(maxWidth: .infinity)
                            .frame(height: max(8, CGFloat(value) * 38))
                            .frame(height: 44, alignment: .bottom)
                        Text(dayLabels[index])
                            .font(.caption2)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(dayLabels[index]), \(Int((value * 100).rounded())) percent complete")
                }
            }
            .animation(.easeInOut(duration: 0.25), value: dailyValues)
        }
        .habitFlowCard()
    }
}
