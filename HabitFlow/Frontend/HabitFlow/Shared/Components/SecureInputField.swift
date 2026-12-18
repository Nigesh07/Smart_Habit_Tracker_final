import SwiftUI

struct SecureInputField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var textContentType: UITextContentType? = .password
    var errorMessage: String? = nil
    @State private var isSecured: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(title)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)

            HStack(spacing: AppSpacing.sm) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 20)

                Group {
                    if isSecured {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }
                }
                .font(AppTypography.body)
                .textContentType(textContentType)

                Button {
                    isSecured.toggle()
                } label: {
                    Image(systemName: isSecured ? "eye.slash.fill" : "eye.fill")
                        .foregroundStyle(AppColors.textSecondary)
                }
                .buttonStyle(HabitFlowPressStyle())
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityLabel(isSecured ? "Show password" : "Hide password")
            }
            .padding(.horizontal, AppSpacing.sm)
            .frame(minHeight: 48)
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppSpacing.cornerRadiusSmall, style: .continuous)
                    .stroke(errorMessage == nil ? AppColors.border : AppColors.error, lineWidth: 1)
            )

            if let errorMessage, !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
            }
        }
    }
}
