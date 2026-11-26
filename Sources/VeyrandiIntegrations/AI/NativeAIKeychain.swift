public import Foundation
import Security
public import VeyrandiApplication
import VeyrandiCore

public typealias NativeAIStoredKey = (handle: UUID, secret: String)

public protocol NativeAIKeyStore: Sendable {
    func key(for provider: NativeAIProvider, matching handle: UUID?) async throws -> NativeAIStoredKey?
    func save(_ key: String, for provider: NativeAIProvider, handle: UUID) async throws
    func handles(for provider: NativeAIProvider) async throws -> Set<UUID>
    func remove(for provider: NativeAIProvider, handle: UUID) async throws
}

public actor NativeAIKeychain: NativeAIKeyStore {
    private let service: String
    private let keychainQuery: [CFString: Any]

    private let activeHandle: @Sendable (NativeAIProvider) async throws -> UUID?

    public init(
        namespace: UUID?,
        activeHandle: @escaping @Sendable (NativeAIProvider) async throws -> UUID?
    ) {
        self.activeHandle = activeHandle
        self.service = "dev.po4yka.veyrandi.ai.user-credentials." + (namespace?.uuidString ?? "personal")
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }

    #if os(macOS)
        init(
            service: String, fileKeychain: sending SecKeychain,
            activeHandle: @escaping @Sendable (NativeAIProvider) async throws -> UUID?
        ) {
            self.activeHandle = activeHandle
            self.service = service
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
        }
    #endif

    public func key(for provider: NativeAIProvider, matching handle: UUID?) async throws -> NativeAIStoredKey? {
        guard let active = try await activeHandle(provider), handle == nil || handle == active else { return nil }
        var query = identity(provider)
        query[kSecAttrAccount] = active.uuidString
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return try mapped {
            guard try FXKeychainCredentials.found(status) else { return nil }
            return (active, try FXKeychainCredentials.token(result as? Data))
        }
    }

    public func save(_ key: String, for provider: NativeAIProvider, handle: UUID) throws {
        guard NativeAIKeychain.isWellFormed(key) else { throw NativeAIFailure.keyRejected }
        var item = identity(provider)
        item[kSecAttrAccount] = handle.uuidString
        item.merge(FXKeychainCredentials.attributes(for: key)) { _, value in value }
        try mapped {
            guard try FXKeychainCredentials.found(SecItemAdd(item as CFDictionary, nil)) else {
                throw NativeAIFailure.keyStoreUnavailable
            }
        }
    }

    public func handles(for provider: NativeAIProvider) throws -> Set<UUID> {
        var query = identity(provider)
        query[kSecReturnAttributes] = true
        query[kSecMatchLimit] = kSecMatchLimitAll
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return try mapped {
            guard try FXKeychainCredentials.found(status) else { return [] }
            guard let items = result as? [[CFString: Any]] else { throw NativeAIFailure.keyStoreUnavailable }
            return Set(
                try items.map { item in
                    guard let account = item[kSecAttrAccount] as? String, let handle = UUID(uuidString: account) else {
                        throw NativeAIFailure.keyStoreUnavailable
                    }
                    return handle
                })
        }
    }

    public func remove(for provider: NativeAIProvider, handle: UUID) throws {
        var query = identity(provider)
        query[kSecAttrAccount] = handle.uuidString
        try mapped { _ = try FXKeychainCredentials.found(SecItemDelete(query as CFDictionary)) }
    }

    public static func isWellFormed(_ key: String) -> Bool {
        (8...512).contains(key.utf8.count) && key.utf8.allSatisfy { (33...126).contains($0) }
    }

    private func identity(_ provider: NativeAIProvider) -> [CFString: Any] {
        let identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service + "." + provider.rawValue,
            kSecAttrSynchronizable: false,
        ]
        return identity.merging(keychainQuery) { _, value in value }
    }

    private func mapped<T>(_ body: () throws -> T) throws -> T {
        do { return try body() } catch is FXError { throw NativeAIFailure.keyStoreUnavailable }
    }
}
