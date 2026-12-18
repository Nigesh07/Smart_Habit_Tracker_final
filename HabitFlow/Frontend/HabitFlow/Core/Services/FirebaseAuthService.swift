import Foundation
import FirebaseCore
import FirebaseAuth

private final class AuthListenerToken {
    let handle: AuthStateDidChangeListenerHandle
    init(handle: AuthStateDidChangeListenerHandle) {
        self.handle = handle
    }
}

final class FirebaseAuthService: AuthServiceProtocol {
    var currentUser: AuthSessionUser? {
        guard FirebaseApp.app() != nil, let user = Auth.auth().currentUser else {
            return nil
        }
        return AuthSessionUser(uid: user.uid, email: user.email, displayName: user.displayName)
    }

    func register(email: String, password: String) async throws -> AuthSessionUser {
        guard FirebaseApp.app() != nil else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            return AuthSessionUser(
                uid: result.user.uid,
                email: result.user.email,
                displayName: result.user.displayName
            )
        } catch {
            throw AppError.mapAuthError(error)
        }
    }

    func signIn(email: String, password: String) async throws -> AuthSessionUser {
        guard FirebaseApp.app() != nil else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            return AuthSessionUser(
                uid: result.user.uid,
                email: result.user.email,
                displayName: result.user.displayName
            )
        } catch {
            throw AppError.mapAuthError(error)
        }
    }

    func sendPasswordReset(email: String) async throws {
        guard FirebaseApp.app() != nil else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch {
            let mapped = AppError.mapAuthError(error)
            // Keep neutral behavior if userNotFound, surface network/invalid email errors safely.
            if case .authentication(let msg) = mapped, msg.contains("Invalid email or password") {
                return
            }
            throw mapped
        }
    }

    func signOut() throws {
        guard FirebaseApp.app() != nil else { return }
        do {
            try Auth.auth().signOut()
        } catch {
            throw AppError.mapAuthError(error)
        }
    }

    func observeAuthState(_ onChange: @escaping (AuthSessionUser?) -> Void) -> AnyObject {
        guard FirebaseApp.app() != nil else {
            onChange(nil)
            return NSObject()
        }

        let handle = Auth.auth().addStateDidChangeListener { _, user in
            if let user {
                onChange(AuthSessionUser(uid: user.uid, email: user.email, displayName: user.displayName))
            } else {
                onChange(nil)
            }
        }
        return AuthListenerToken(handle: handle)
    }

    func removeAuthStateObserver(_ token: AnyObject) {
        guard FirebaseApp.app() != nil, let authToken = token as? AuthListenerToken else { return }
        Auth.auth().removeStateDidChangeListener(authToken.handle)
    }
}
