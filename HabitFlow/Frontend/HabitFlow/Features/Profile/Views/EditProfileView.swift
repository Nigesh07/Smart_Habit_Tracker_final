import SwiftUI

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditProfileViewModel

    init(dependencies: AppDependencies) {
        _viewModel = StateObject(
            wrappedValue: EditProfileViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                userRepository: dependencies.userRepository
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                CustomTextField(
                    title: "Full Name",
                    placeholder: "Enter your full name",
                    text: $viewModel.name,
                    systemImage: "person.fill",
                    textContentType: .name,
                    autocapitalization: .words,
                    errorMessage: viewModel.nameError
                )
                .habitFlowCard()

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.error)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                PrimaryButton(
                    title: "Save Name",
                    systemImage: "checkmark.circle.fill",
                    isLoading: viewModel.isSaving
                ) {
                    hideKeyboard()
                    Task {
                        if await viewModel.saveName() {
                            dismiss()
                        }
                    }
                }
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
    }
}
