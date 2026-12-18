import SwiftUI

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading: Bool = false
    var isDisabled: Bool = false
    var style: ButtonStyleKind = .primary
    let action: () -> Void

    enum ButtonStyleKind {
        case primary
        case secondary
        case destructive
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.xs) {
                if isLoading {
                    ProgressView()
                        .tint(foregroundColor)
                        .accessibilityLabel("Loading")
                } else {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.body.weight(.semibold))
                    }
                    Text(title)
                        .font(AppTypography.headline)
                        .contentTransition(.opacity)
                }
            }
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .padding(.horizontal, AppSpacing.md)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
            .opacity(isDisabled ? 0.55 : 1)
        }
        .buttonStyle(HabitFlowPressStyle())
        .disabled(isDisabled || isLoading)
        .accessibilityLabel(isLoading ? "(title), loading" : title)
    }

    private var foregroundColor: Color {
        switch style {
        case .primary, .destructive:
            return .white
        case .secondary:
            return AppColors.primary
        }
    }

    private var backgroundColor: Color {
        switch style {
        case .primary:
            return AppColors.primary
        case .secondary:
            return AppColors.softMint
        case .destructive:
            return AppColors.error
        }
    }
}
