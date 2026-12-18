import SwiftUI

struct HabitHistoryRow: View {
    let entry: HabitHistoryEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(DateHelper.displayDate(entry.date))
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textPrimary)

                Text(entry.dateKey)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }

            Spacer()

            if entry.isMissed {
                HStack(spacing: 4) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption2)
                    Text("Missed")
                        .font(AppTypography.caption)
                }
                .foregroundStyle(AppColors.error)
                .padding(.horizontal, AppSpacing.xs)
                .padding(.vertical, 4)
                .background(AppColors.error.opacity(0.14))
                .clipShape(Capsule())
            } else if let status = entry.status {
                StatusBadge(status: status, isScheduled: entry.isScheduled)
            } else {
                StatusBadge(status: .pending, isScheduled: false)
            }
        }
        .padding(.vertical, AppSpacing.xs)
    }
}
