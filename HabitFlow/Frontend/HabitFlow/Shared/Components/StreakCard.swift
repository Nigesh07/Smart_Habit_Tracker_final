import SwiftUI

struct StreakCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    var tintColor: Color = AppColors.accent

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tintColor)
                    .padding(AppSpacing.xs)
                    .background(tintColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                Spacer()
            }

            Text(value)
                .font(AppTypography.statNumber)
                .foregroundStyle(AppColors.textPrimary)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textPrimary)
                Text(subtitle)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .habitFlowCard()
        .accessibilityElement(children: .combine)
    }
}
