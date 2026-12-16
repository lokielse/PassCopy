import Foundation
import Security

/// Stores the raw vault key so Touch ID can unlock without the master password.
public protocol VaultKeyStore: AnyObject {
    var hasKey: Bool { get }
    func save(_ key: Data) throws
    func load() throws -> Data?
    func delete() throws
}

public struct KeychainError: Error, Equatable {
    public let status: OSStatus
}

/// Generic-password item in the legacy login keychain. The app is unsigned, so the
/// data-protection keychain and biometry access control are unavailable; Touch ID is
/// enforced by the app before calling `load()`.
public final class KeychainVaultKeyStore: VaultKeyStore {
    private let service: String
    private let account: String

    public init(service: String = "PassCopy", account: String = "vault-key") {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    public var hasKey: Bool {
        var query = baseQuery
        query[kSecReturnAttributes as String] = true
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    public func save(_ key: Data) throws {
        try delete()
        var query = baseQuery
        query[kSecValueData as String] = key
        query[kSecAttrLabel as String] = "PassCopy vault key"
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    public func load() throws -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError(status: status) }
        return result as? Data
    }

    public func delete() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }
}
