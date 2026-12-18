import Foundation

@MainActor
final class EditProfileViewModel: ObservableObject {
    @Published var name: String
    @Published var nameError: String?
    @Published var errorMessage: String?
    @Published var isSaving: Bool = false

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let userRepository: UserRepositoryProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        userRepository: UserRepositoryProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.userRepository = userRepository
        self.name = appState.currentUser?.name ?? ""
    }

    func saveName() async -> Bool {
        guard !isSaving else { return false }

        nameError = Validators.validateName(name).errorMessage
        errorMessage = nil
        guard nameError == nil else { return false }

        guard let uid = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return false
        }

        isSaving = true
        defer { isSaving = false }

        let trimmed = name.trimmed
        do {
            try await userRepository.updateUserName(uid: uid, name: trimmed)
            appState.currentUser?.name = trimmed
            appState.currentUser?.updatedAt = Date()
            return true
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
            return false
        }
    }
}
