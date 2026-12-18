import SwiftUI

struct AddHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: AddHabitViewModel

    init(dependencies: AppDependencies) {
        _viewModel = StateObject(
            wrappedValue: AddHabitViewModel(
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
                        isEditing: false,
                        validationError: viewModel.validationError
                    )

                    if let errorMessage = viewModel.errorMessage {
                        ErrorBanner(message: errorMessage)
                    }

                    PrimaryButton(
                        title: "Save Habit",
                        systemImage: "checkmark.circle.fill",
                        isLoading: viewModel.isSaving
                    ) {
                        hideKeyboard()
                        Task {
                            _ = await viewModel.saveHabit()
                        }
                    }
                    .padding(.top, AppSpacing.xs)
                }
                .padding(AppSpacing.md)
            }
            .background(AppColors.background.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Add New Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .alert("Habit Created", isPresented: $viewModel.didSaveSuccessfully) {
                Button("Done") {
                    dismiss()
                }
            } message: {
                Text("Your habit was added and is syncing in the background.")
            }
        }
    }
}
