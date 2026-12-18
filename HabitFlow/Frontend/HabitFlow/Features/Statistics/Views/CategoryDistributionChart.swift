import SwiftUI
import Charts

struct CategoryDistributionChart: View {
    let items: [CategoryStatItem]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionHeader(title: "Category Distribution")

            if items.isEmpty {
                Text("Add active habits to see category insights.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                Chart(items) { item in
                    BarMark(
                        x: .value("Habits", item.habitCount),
                        y: .value("Category", item.category.displayName)
                    )
                    .foregroundStyle(AppColors.color(for: item.category))
                    .cornerRadius(6)
                }
                .frame(height: max(140, CGFloat(items.count) * 34))
            }
        }
        .habitFlowCard()
    }
}
