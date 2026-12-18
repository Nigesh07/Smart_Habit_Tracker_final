import SwiftUI

struct StatusBadge: View {
    let status: HabitStatus
    var isScheduled: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isScheduled ? status.systemImage : "calendar.badge.minus")
                .font(.caption2.weight(.semibold))
            Text(isScheduled ? status.displayName : "Unscheduled")
                .font(AppTypography.caption)
        }
        .foregroundStyle(badgeColor)
        .padding(.horizontal, AppSpacing.xs)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.14))
        .clipShape(Capsule())
    }

    private var badgeColor: Color {
        isScheduled ? AppColors.color(for: status) : AppColors.textSecondary
    }
}
