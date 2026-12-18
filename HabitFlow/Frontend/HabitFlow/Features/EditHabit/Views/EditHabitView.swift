import SwiftUI

struct EditHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditHabitViewModel

    init(habit: HabitModel, dependencies: AppDependencies) {
        _viewModel = StateObject(
            wrappedValue: EditHabitViewModel(
                habit: habit,
                appState: dependencies.appState,
                authService: dependencies.authService,
                habitRepository: dependencies.habitRepository,
                notificationService: dependencies.notificationService
            )
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    HabitFormView(
                        form: $viewModel.form,
                        isEditing: true,
                        validationError: viewModel.validationError
                    )

                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.error)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    PrimaryButton(
                        title: "Update Habit",
                        systemImage: "checkmark.circle.fill",
                        isLoading: viewModel.isSaving
                    ) {
                        hideKeyboard()
                        Task {
                            let saved = await viewModel.saveChanges()
                            if saved {
                                dismiss()
                            }
                        }
                    }
                    .padding(.top, AppSpacing.xs)
                }
                .padding(AppSpacing.md)
            }
            .background(AppColors.background.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
