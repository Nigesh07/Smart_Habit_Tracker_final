import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var form = AuthFormModel()
    @Published var emailError: String?
    @Published var passwordError: String?
    @Published var generalError: String?
    @Published var isLoading: Bool = false

    private let authService: AuthServiceProtocol

    init(authService: AuthServiceProtocol) {
        self.authService = authService
    }

    func login() async {
        guard !isLoading else { return }

        emailError = Validators.validateEmail(form.email).errorMessage
        passwordError = form.password.isEmpty ? "Password is required." : nil
        generalError = nil

        guard emailError == nil, passwordError == nil else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await authService.signIn(
                email: form.email.trimmed,
                password: form.password
            )
        } catch let error as AppError {
            generalError = error.localizedDescription
        } catch {
            generalError = AppError.mapAuthError(error).localizedDescription
        }
    }
}
