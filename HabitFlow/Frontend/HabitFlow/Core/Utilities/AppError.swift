import Foundation
import FirebaseAuth
import FirebaseFirestore
import LocalAuthentication

enum AppError: LocalizedError, Equatable, Identifiable {
    case missingFirebaseConfig(String)
    case validation(String)
    case authentication(String)
    case networkUnavailable
    case permissionDenied
    case databaseReadFailed(String)
    case databaseWriteFailed(String)
    case habitCreationFailed
    case habitUpdateFailed
    case habitDeletionFailed
    case biometricUnavailable(String)
    case biometricFailed(String)
    case biometricCancelled
    case notificationPermissionDenied
    case syncFailed(String)
    case sessionExpired
    case unknown(String)

    var id: String { localizedDescription }

    var errorDescription: String? {
        switch self {
        case .missingFirebaseConfig(let detail):
            return detail
        case .validation(let message):
            return message
        case .authentication(let message):
            return message
        case .networkUnavailable:
            return "Unable to connect to the internet. Please check your connection and try again."
        case .permissionDenied:
            return "You do not have permission to access this data."
        case .databaseReadFailed(let message):
            return message.isEmpty ? "Could not load your data. Please try again." : message
        case .databaseWriteFailed(let message):
            return message.isEmpty ? "Could not save your changes. Please try again." : message
        case .habitCreationFailed:
            return "Failed to create habit. Please try again."
        case .habitUpdateFailed:
            return "Failed to update habit. Please try again."
        case .habitDeletionFailed:
            return "Failed to permanently delete habit and its history. Please retry."
        case .biometricUnavailable(let reason):
            return reason
        case .biometricFailed(let reason):
            return reason
        case .biometricCancelled:
            return "Biometric verification was cancelled."
        case .notificationPermissionDenied:
            return "Notification permissions are disabled. You can enable them in iOS Settings."
        case .syncFailed(let message):
            return message.isEmpty ? "Synchronization failed. Changes will retry automatically." : message
        case .sessionExpired:
            return "Your session is no longer active. Please sign in again."
        case .unknown(let message):
            return message.isEmpty ? "An unexpected error occurred. Please try again." : message
        }
    }

    var isRetryable: Bool {
        switch self {
        case .networkUnavailable, .databaseReadFailed, .databaseWriteFailed,
             .habitCreationFailed, .habitUpdateFailed, .habitDeletionFailed,
             .syncFailed, .biometricFailed:
            return true
        default:
            return false
        }
    }

    static func mapAuthError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        let nsError = error as NSError
        if let authCode = AuthErrorCode(rawValue: nsError.code), nsError.domain == AuthErrorDomain {
            switch authCode {
            case .invalidEmail:
                return .authentication("The email address is badly formatted.")
            case .wrongPassword, .invalidCredential, .userNotFound:
                return .authentication("Invalid email or password. Please check your credentials and try again.")
            case .emailAlreadyInUse:
                return .authentication("An account with this email address already exists.")
            case .weakPassword:
                return .authentication("Password must be at least \(AppConfig.minimumPasswordLength) characters.")
            case .userDisabled:
                return .authentication("This account has been disabled. Please contact support.")
            case .networkError:
                return .networkUnavailable
            case .tooManyRequests:
                return .authentication("Too many attempts. Please wait a moment and try again.")
            case .requiresRecentLogin:
                return .authentication("For your security, please sign in again before completing this action.")
            case .operationNotAllowed:
                return .authentication("Email/Password sign-in is not enabled in Firebase Authentication.")
            default:
                let detail = nsError.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
                return .authentication(detail.isEmpty ? "Authentication failed. Please try again." : detail)
            }
        }
        if nsError.domain == NSURLErrorDomain {
            return .networkUnavailable
        }
        return .authentication("Authentication could not be completed. Please try again.")
    }

    static func mapFirestoreError(_ error: Error, fallback: AppError? = nil) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        let nsError = error as NSError
        if nsError.domain == FirestoreErrorDomain,
           let code = FirestoreErrorCode.Code(rawValue: nsError.code) {
            switch code {
            case .permissionDenied, .unauthenticated:
                return .permissionDenied
            case .unavailable, .deadlineExceeded:
                return .networkUnavailable
            default:
                return fallback ?? .databaseWriteFailed("A database error occurred. Please try again.")
            }
        }
        if nsError.domain == NSURLErrorDomain {
            return .networkUnavailable
        }
        return fallback ?? .unknown("An unexpected data error occurred.")
    }

    static func mapLocalAuthError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        let nsError = error as NSError
        if nsError.domain == LAErrorDomain,
           let code = LAError.Code(rawValue: nsError.code) {
            switch code {
            case .userCancel, .appCancel, .systemCancel:
                return .biometricCancelled
            case .biometryLockout:
                return .biometricFailed("Biometrics are locked due to too many failed attempts. Use your device passcode or password.")
            case .biometryNotAvailable:
                return .biometricUnavailable("Biometric authentication is not available on this device.")
            case .biometryNotEnrolled:
                return .biometricUnavailable("No Face ID or Touch ID is enrolled on this device.")
            case .passcodeNotSet:
                return .biometricUnavailable("Set a device passcode in Settings to use biometric protection.")
            case .authenticationFailed:
                return .biometricFailed("Biometric recognition failed. Please try again.")
            default:
                return .biometricFailed("Unable to verify your identity.")
            }
        }
        return .biometricFailed("Biometric verification failed.")
    }
}
