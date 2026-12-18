import Foundation

struct AuthSessionUser: Equatable {
    let uid: String
    let email: String?
    let displayName: String?
}

protocol AuthServiceProtocol: AnyObject {
    var currentUser: AuthSessionUser? { get }

    func register(email: String, password: String) async throws -> AuthSessionUser
    func signIn(email: String, password: String) async throws -> AuthSessionUser
    func sendPasswordReset(email: String) async throws
    func signOut() throws
    func observeAuthState(_ onChange: @escaping (AuthSessionUser?) -> Void) -> AnyObject
    func removeAuthStateObserver(_ token: AnyObject)
}
