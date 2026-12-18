import SwiftUI

struct DailyProgressCard: View {
    let model: DashboardModel

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            ProgressRing(
                progress: model.progressFraction,
                lineWidth: 10,
                size: 108,
                tintColor: .white,
                trackColor: .white.opacity(0.22),
                labelColor: .white,
                detailColor: .white.opacity(0.78)
            )

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("Today's Progress")
                    .font(AppTypography.headline)
                    .foregroundStyle(.white)

                Text(model.motivationalMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(.white.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: AppSpacing.xs) {
                    statPill(title: "Done", count: model.completedToday, color: AppColors.freshGreen)
                    statPill(title: "Pending", count: model.pendingToday, color: AppColors.secondary)
                    statPill(title: "Skipped", count: model.skippedToday, color: AppColors.accent)
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpacing.md)
        .background(AppColors.primary)
        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusLarge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusLarge, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: AppColors.primary.opacity(0.16), radius: 18, x: 0, y: 8)
    }

    private func statPill(title: String, count: Int, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(count)")
                .font(AppTypography.subheadline.weight(.bold))
                .foregroundStyle(.white)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.78))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(color.opacity(0.24))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
