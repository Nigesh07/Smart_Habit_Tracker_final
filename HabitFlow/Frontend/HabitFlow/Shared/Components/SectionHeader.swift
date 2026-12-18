import SwiftUI

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(title)
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            Spacer(minLength: AppSpacing.xs)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.primary)
                    .frame(minHeight: 44)
                    .buttonStyle(HabitFlowPressStyle())
            }
        }
        .accessibilityElement(children: .contain)
    }
}
