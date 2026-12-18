import Foundation
import Security

protocol KeychainServiceProtocol: AnyObject {
    func saveBiometricBoundUID(_ uid: String) throws
    func getBiometricBoundUID() -> String?
    func clearBiometricBinding()
}

final class KeychainService: KeychainServiceProtocol {
    private let service: String
    private let account: String

    init(
        service: String = Constants.Keychain.service,
        account: String = Constants.Keychain.biometricUIDAccount
    ) {
        self.service = service
        self.account = account
    }

    func saveBiometricBoundUID(_ uid: String) throws {
        guard let data = uid.data(using: .utf8) else {
            throw AppError.unknown("Unable to encode account binding data.")
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemCopyMatching(query as CFDictionary, nil)
        if status == errSecSuccess {
            let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            guard updateStatus == errSecSuccess else {
                throw AppError.unknown("Unable to update secure biometric binding.")
            }
        } else {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw AppError.unknown("Unable to store secure biometric binding.")
            }
        }
    }

    func getBiometricBoundUID() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let uid = String(data: data, encoding: .utf8),
              !uid.isEmpty else {
            return nil
        }
        return uid
    }

    func clearBiometricBinding() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
