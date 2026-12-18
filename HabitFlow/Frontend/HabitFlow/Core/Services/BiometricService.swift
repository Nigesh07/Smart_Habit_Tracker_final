import Foundation
import LocalAuthentication

enum BiometricKind: Equatable {
    case faceID
    case touchID
    case opticID
    case none

    var displayName: String {
        switch self {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        case .none: return "Biometrics"
        }
    }

    var systemImage: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.shield"
        }
    }
}

struct BiometricCapability: Equatable {
    let isAvailable: Bool
    let isPasscodeAvailable: Bool
    let kind: BiometricKind
    let unavailableReason: String?
}

protocol BiometricServiceProtocol: AnyObject {
    func checkCapability() -> BiometricCapability
    func authenticateWithBiometrics(reason: String) async throws
    func authenticateWithPasscodeFallback(reason: String) async throws
}

final class BiometricService: BiometricServiceProtocol {
    func checkCapability() -> BiometricCapability {
        let context = LAContext()
        var bioError: NSError?
        let canBio = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &bioError)

        var passcodeError: NSError?
        let canPasscode = LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &passcodeError)

        let kind: BiometricKind
        switch context.biometryType {
        case .faceID:
            kind = .faceID
        case .touchID:
            kind = .touchID
        case .opticID:
            kind = .opticID
        case .none:
            kind = .none
        @unknown default:
            kind = .none
        }

        let reason: String? = canBio ? nil : bioError.map { AppError.mapLocalAuthError($0).localizedDescription }
        return BiometricCapability(
            isAvailable: canBio,
            isPasscodeAvailable: canPasscode,
            kind: kind,
            unavailableReason: reason
        )
    }

    func authenticateWithBiometrics(reason: String) async throws {
        try await evaluate(policy: .deviceOwnerAuthenticationWithBiometrics, reason: reason)
    }

    func authenticateWithPasscodeFallback(reason: String) async throws {
        try await evaluate(policy: .deviceOwnerAuthentication, reason: reason)
    }

    private func evaluate(policy: LAPolicy, reason: String) async throws {
        let context = LAContext()
        context.localizedFallbackTitle = "Use Passcode"
        var authError: NSError?
        guard context.canEvaluatePolicy(policy, error: &authError) else {
            if let authError {
                throw AppError.mapLocalAuthError(authError)
            }
            throw AppError.biometricUnavailable("Authentication is not available on this device.")
        }

        do {
            let success = try await context.evaluatePolicy(policy, localizedReason: reason)
            if !success {
                throw AppError.biometricFailed("Authentication did not succeed.")
            }
        } catch {
            throw AppError.mapLocalAuthError(error)
        }
    }
}
