import SwiftUI

struct GreetingHeader: View {
    let greeting: String
    let userName: String
    let formattedDate: String
    let syncStatus: SyncStatus

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            HStack(alignment: .center) {
                Text(formattedDate)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)

                Spacer()

                if syncStatus.isOfflineOrPending {
                    Label(syncStatus.label, systemImage: "icloud.slash")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.accent)
                        .padding(.horizontal, AppSpacing.xs)
                        .padding(.vertical, 3)
                        .background(AppColors.accent.opacity(0.14))
                        .clipShape(Capsule())
                }
            }

            Text("\(greeting), \(userName)")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
