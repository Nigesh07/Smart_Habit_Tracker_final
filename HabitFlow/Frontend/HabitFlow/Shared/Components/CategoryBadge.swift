import SwiftUI

struct CategoryBadge: View {
    let category: HabitCategory

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: category.systemImage)
                .font(.caption2.weight(.semibold))
            Text(category.displayName)
                .font(AppTypography.caption)
        }
        .foregroundStyle(AppColors.color(for: category))
        .padding(.horizontal, AppSpacing.xs)
        .padding(.vertical, 4)
        .background(AppColors.color(for: category).opacity(0.14))
        .clipShape(Capsule())
    }
}
