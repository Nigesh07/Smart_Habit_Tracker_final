import Foundation

@MainActor
final class ForgotPasswordViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var emailError: String?
    @Published var generalError: String?
    @Published var isLoading: Bool = false
    @Published var confirmationMessage: String?

    private let authService: AuthServiceProtocol

    init(authService: AuthServiceProtocol) {
        self.authService = authService
    }

    func sendResetLink() async {
        guard !isLoading else { return }

        emailError = Validators.validateEmail(email).errorMessage
        generalError = nil
        confirmationMessage = nil

        guard emailError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            try await authService.sendPasswordReset(email: email.trimmed)
            confirmationMessage = "If an account exists for \(email.trimmed), a password reset link has been sent. Please check your inbox."
        } catch let error as AppError {
            generalError = error.localizedDescription
        } catch {
            generalError = AppError.mapAuthError(error).localizedDescription
        }
    }
}
