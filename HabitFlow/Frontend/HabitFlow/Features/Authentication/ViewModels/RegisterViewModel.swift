import Foundation

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var form = AuthFormModel()
    @Published var nameError: String?
    @Published var emailError: String?
    @Published var passwordError: String?
    @Published var confirmPasswordError: String?
    @Published var generalError: String?
    @Published var isLoading: Bool = false

    private let authService: AuthServiceProtocol
    private let userRepository: UserRepositoryProtocol
    private let appState: AppState

    init(
        authService: AuthServiceProtocol,
        userRepository: UserRepositoryProtocol,
        appState: AppState
    ) {
        self.authService = authService
        self.userRepository = userRepository
        self.appState = appState
    }

    func register(onRegistrationStarted: (String) -> Void) async {
        guard !isLoading else { return }

        nameError = Validators.validateName(form.fullName).errorMessage
        emailError = Validators.validateEmail(form.email).errorMessage
        passwordError = Validators.validatePassword(form.password).errorMessage
        confirmPasswordError = Validators.validatePasswordConfirmation(
            form.password,
            confirmation: form.confirmPassword
        ).errorMessage
        generalError = nil

        guard nameError == nil,
              emailError == nil,
              passwordError == nil,
              confirmPasswordError == nil else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let authUser = try await authService.register(
                email: form.email.trimmed,
                password: form.password
            )
            onRegistrationStarted(authUser.uid)

            let userProfile = UserModel(
                uid: authUser.uid,
                name: form.fullName.trimmed,
                email: form.email.trimmed,
                timeZoneIdentifier: TimeZone.current.identifier
            )

            do {
                try await userRepository.createUserProfile(userProfile)
                appState.currentUser = userProfile
            } catch {
                // Roll back partial session cleanly if Firestore profile creation fails.
                try? authService.signOut()
                throw error
            }
        } catch let error as AppError {
            generalError = error.localizedDescription
        } catch {
            generalError = AppError.mapAuthError(error).localizedDescription
        }
    }
}
