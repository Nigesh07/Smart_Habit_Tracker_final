import SwiftUI

struct StatusSelector: View {
    let selectedStatus: HabitStatus
    var isEnabled: Bool = true
    let onSelect: (HabitStatus) -> Void

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            ForEach(HabitStatus.allCases) { status in
                let isSelected = selectedStatus == status
                let color = AppColors.color(for: status)

                Button {
                    onSelect(status)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: status.systemImage)
                            .font(.caption.weight(.semibold))
                        Text(status.displayName)
                            .font(AppTypography.caption)
                    }
                    .foregroundStyle(isSelected ? .white : color)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppSpacing.xs)
                    .background(isSelected ? color : color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
                }
                .disabled(!isEnabled)
                .accessibilityLabel("Mark \(status.displayName)")
            }
        }
        .opacity(isEnabled ? 1.0 : 0.5)
    }
}
