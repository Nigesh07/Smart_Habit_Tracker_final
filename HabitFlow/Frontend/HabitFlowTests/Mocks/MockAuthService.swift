import Foundation
@testable import HabitFlow

final class MockAuthService: AuthServiceProtocol {
    var currentUser: AuthSessionUser?
    var registerError: Error?
    var signInError: Error?
    var passwordResetError: Error?
    var signOutError: Error?
    private var observers: [UUID: (AuthSessionUser?) -> Void] = [:]

    private final class Token: NSObject {
        let id: UUID
        init(id: UUID) { self.id = id }
    }

    init(currentUser: AuthSessionUser? = AuthSessionUser(uid: "user-1", email: "user@test.com", displayName: "Test User")) {
        self.currentUser = currentUser
    }

    func register(email: String, password: String) async throws -> AuthSessionUser {
        if let registerError { throw registerError }
        let user = AuthSessionUser(uid: "uid-\(UUID().uuidString.prefix(6))", email: email, displayName: nil)
        currentUser = user
        observers.values.forEach { $0(user) }
        return user
    }

    func signIn(email: String, password: String) async throws -> AuthSessionUser {
        if let signInError { throw signInError }
        let user = AuthSessionUser(uid: "user-1", email: email, displayName: "Test User")
        currentUser = user
        observers.values.forEach { $0(user) }
        return user
    }

    func sendPasswordReset(email: String) async throws {
        if let passwordResetError { throw passwordResetError }
    }

    func signOut() throws {
        if let signOutError { throw signOutError }
        currentUser = nil
        observers.values.forEach { $0(nil) }
    }

    func observeAuthState(_ onChange: @escaping (AuthSessionUser?) -> Void) -> AnyObject {
        let id = UUID()
        observers[id] = onChange
        onChange(currentUser)
        return Token(id: id)
    }

    func removeAuthStateObserver(_ token: AnyObject) {
        if let t = token as? Token { observers.removeValue(forKey: t.id) }
    }
}
