import Foundation

struct BiometricState: Equatable {
    var capability: BiometricCapability
    var isAuthenticating: Bool = false
    var errorMessage: String?
    var isLockedOut: Bool = false
}
