public import Foundation
import Security
public import VeyrandiApplication
import VeyrandiCore

public protocol NativeAIKeyStore: Sendable {
    func key(for provider: NativeAIProvider, matching handle: UUID?) async throws -> String?
    func save(_ key: String, for provider: NativeAIProvider, handle: UUID) async throws
    func remove(for provider: NativeAIProvider) async throws
}

public actor NativeAIKeychain: NativeAIKeyStore {
    private let service: String
    private let keychainQuery: [CFString: Any]

    public init(service: String = "dev.po4yka.veyrandi.ai.user-credentials") {
        self.service = service
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }

    #if os(macOS)
        init(service: String, fileKeychain: sending SecKeychain) {
            self.service = service
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
        }
    #endif

    public func key(for provider: NativeAIProvider, matching handle: UUID?) throws -> String? {
        var query = identity(provider)
        if let handle { query[kSecAttrGeneric] = Data(handle.uuidString.utf8) }
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return try mapped {
            guard try FXKeychainCredentials.found(status) else { return nil }
            return try FXKeychainCredentials.token(result as? Data)
        }
    }

    public func save(_ key: String, for provider: NativeAIProvider, handle: UUID) throws {
        guard NativeAIKeychain.isWellFormed(key) else { throw NativeAIFailure.keyRejected }
        var attributes = FXKeychainCredentials.attributes(for: key)
        attributes[kSecAttrGeneric] = Data(handle.uuidString.utf8)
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
