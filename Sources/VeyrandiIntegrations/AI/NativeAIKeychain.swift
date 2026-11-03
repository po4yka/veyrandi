import Foundation
import Security
public import VeyrandiApplication
import VeyrandiCore

/// Where AI keys live. Tests and isolated UI tests use a store in memory.
public protocol NativeAIKeyStore: Sendable {
    func key(for provider: NativeAIProvider) async throws -> String?
    func save(_ key: String, for provider: NativeAIProvider) async throws
    func remove(for provider: NativeAIProvider) async throws
}

/// AI keys in the Keychain of this device: available only while it is unlocked, never synchronized, and never
/// part of a backup that moves to another device. It uses the same item rules as the rate provider keys.
public actor NativeAIKeychain: NativeAIKeyStore {
    private let service: String
    private let keychainQuery: [CFString: Any]

    public init(service: String = "dev.po4yka.veyrandi.ai.user-credentials") {
        self.service = service
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }

    #if os(macOS)
        /// An unsigned macOS test host has no data protection Keychain, so tests pass a temporary file Keychain.
        init(service: String, fileKeychain: sending SecKeychain) {
            self.service = service
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
        }
    #endif

    public func key(for provider: NativeAIProvider) throws -> String? {
        var query = identity(provider)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return try mapped {
            guard try FXKeychainCredentials.found(status) else { return nil }
            return try FXKeychainCredentials.token(result as? Data)
        }
    }

    public func save(_ key: String, for provider: NativeAIProvider) throws {
        guard NativeAIKeychain.isWellFormed(key) else { throw NativeAIFailure.keyRejected }
        let attributes = FXKeychainCredentials.attributes(for: key)
        try mapped {
            let status = SecItemUpdate(identity(provider) as CFDictionary, attributes as CFDictionary)
            if !(try FXKeychainCredentials.found(status)) {
                let item = identity(provider).merging(attributes) { _, value in value }
                guard try FXKeychainCredentials.found(SecItemAdd(item as CFDictionary, nil)) else {
                    throw NativeAIFailure.keyStoreUnavailable
                }
            }
        }
    }

    public func remove(for provider: NativeAIProvider) throws {
        try mapped { _ = try FXKeychainCredentials.found(SecItemDelete(identity(provider) as CFDictionary)) }
    }

    /// A key is 8 to 512 printable ASCII characters without spaces.
    public static func isWellFormed(_ key: String) -> Bool {
        (8...512).contains(key.utf8.count) && key.utf8.allSatisfy { (33...126).contains($0) }
    }

    private func identity(_ provider: NativeAIProvider) -> [CFString: Any] {
        let identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: provider.rawValue,
            kSecAttrSynchronizable: false,
        ]
        return identity.merging(keychainQuery) { _, value in value }
    }

    private func mapped<T>(_ body: () throws -> T) throws -> T {
        do { return try body() } catch is FXError { throw NativeAIFailure.keyStoreUnavailable }
    }
}
