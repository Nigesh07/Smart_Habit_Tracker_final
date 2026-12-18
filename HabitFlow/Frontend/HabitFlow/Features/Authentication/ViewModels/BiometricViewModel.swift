import Foundation

@MainActor
final class BiometricViewModel: ObservableObject {
    @Published var state: BiometricState

    private let biometricService: BiometricServiceProtocol
    private let keychainService: KeychainServiceProtocol

    init(
        biometricService: BiometricServiceProtocol,
        keychainService: KeychainServiceProtocol
    ) {
        self.biometricService = biometricService
        self.keychainService = keychainService
        self.state = BiometricState(capability: biometricService.checkCapability())
    }

    func refreshCapability() {
        state.capability = biometricService.checkCapability()
    }

    func enableBiometricProtection(for userId: String) async -> Bool {
        guard !state.isAuthenticating else { return false }
        state.isAuthenticating = true
        state.errorMessage = nil
        defer { state.isAuthenticating = false }

        do {
            try await biometricService.authenticateWithBiometrics(
                reason: "Verify your identity to protect your HabitFlow routines."
            )
            try keychainService.saveBiometricBoundUID(userId)
            return true
        } catch let error as AppError {
            state.errorMessage = error.localizedDescription
            return false
        } catch {
            state.errorMessage = AppError.mapLocalAuthError(error).localizedDescription
            return false
        }
    }

    func unlock(for userId: String, allowPasscodeFallback: Bool = false) async -> Bool {
        guard !state.isAuthenticating else { return false }

        guard keychainService.getBiometricBoundUID() == userId else {
            state.errorMessage = "Account binding mismatch. Please sign in with your password."
            return false
        }

        state.isAuthenticating = true
        state.errorMessage = nil
        defer { state.isAuthenticating = false }

        do {
            if allowPasscodeFallback {
                try await biometricService.authenticateWithPasscodeFallback(
                    reason: "Unlock HabitFlow to view your personal habits."
                )
            } else {
                try await biometricService.authenticateWithBiometrics(
                    reason: "Unlock HabitFlow to view your personal habits."
                )
            }
            return true
        } catch let error as AppError {
            state.errorMessage = error.localizedDescription
            if case .biometricFailed(let msg) = error, msg.contains("locked") {
                state.isLockedOut = true
            }
            return false
        } catch {
            state.errorMessage = AppError.mapLocalAuthError(error).localizedDescription
            return false
        }
    }
}
