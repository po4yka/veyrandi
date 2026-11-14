public import Foundation
import Security
public import VeyrandiApplication

public actor NativeDataOperationalKeychain: NativeDataOperationalKeyStore {
    private let service: String
    private let keychainQuery: [CFString: Any]
    public init(service: String = "dev.po4yka.veyrandi.local-delivery.operational-key") throws {
        self.service = try Self.validated(service)
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }
    #if os(macOS)
        /// Keeps every item in `fileKeychain`. An unsigned macOS test host has no data protection Keychain
        /// entitlement, and the login Keychain belongs to the host user, so tests pass a temporary file Keychain.
        init(service: String, fileKeychain: sending SecKeychain) throws {
            self.service = try Self.validated(service)
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
        }
    #endif
    private static func validated(_ service: String) throws -> String {
        guard !service.isEmpty, service.count <= 200 else { throw NativeDataOperationalProtectionError.unavailable }
        return service
    }
    public func key(registryStoreID: UUID, artifactID: UUID, createIfMissing: Bool) throws -> Data {
        try requireUnretired(registryStoreID, artifactID: artifactID)
        var query = identity(registryStoreID, artifactID: artifactID)
        query[kSecReturnData] = true; query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if try Self.found(status) {
            let bytes = try Self.keyBytes(result as? Data)
            try requireUnretired(registryStoreID, artifactID: artifactID)
            return bytes
        }
        guard createIfMissing else { throw NativeDataOperationalProtectionError.unavailable }
        var bytes = Data(count: 32)
        let random = bytes.withUnsafeMutableBytes { buffer in
            guard let address = buffer.baseAddress else { return errSecParam }
            return SecRandomCopyBytes(kSecRandomDefault, 32, address)
        }
        guard random == errSecSuccess else { throw NativeDataOperationalProtectionError.unavailable }
        let item = identity(registryStoreID, artifactID: artifactID).merging(Self.attributes(for: bytes)) { _, value in
            value
        }
        let added = SecItemAdd(item as CFDictionary, nil)
        if added == errSecDuplicateItem {
            return try key(registryStoreID: registryStoreID, artifactID: artifactID, createIfMissing: false)
        }
        guard try Self.found(added) else { throw NativeDataOperationalProtectionError.unavailable }
        do { try requireUnretired(registryStoreID, artifactID: artifactID) } catch {
            _ = SecItemDelete(identity(registryStoreID, artifactID: artifactID) as CFDictionary)
            throw error
        }
        return bytes
    }
    public func remove(registryStoreID: UUID, artifactID: UUID) throws {
        let marker = retirementIdentity(registryStoreID, artifactID: artifactID)
            .merging(Self.attributes(for: Data([1]))) { _, value in value }
        let added = SecItemAdd(marker as CFDictionary, nil)
        guard added == errSecSuccess || added == errSecDuplicateItem else {
            throw NativeDataOperationalProtectionError.unavailable
        }
        _ = try Self.found(SecItemDelete(identity(registryStoreID, artifactID: artifactID) as CFDictionary))
    }
    private func requireUnretired(_ registry: UUID, artifactID: UUID) throws {
        var query = retirementIdentity(registry, artifactID: artifactID)
        query[kSecMatchLimit] = kSecMatchLimitOne
        guard !(try Self.found(SecItemCopyMatching(query as CFDictionary, nil))) else {
            throw NativeDataOperationalProtectionError.unavailable
        }
    }
    private func retirementIdentity(_ registry: UUID, artifactID: UUID) -> [CFString: Any] {
        var query = identity(registry, artifactID: artifactID)
        query[kSecAttrAccount] = registry.uuidString + "." + artifactID.uuidString + ".retired"
        return query
    }
    /// Maps a Keychain status: true for success, false for no item, and a store error for every other status.
    static func found(_ status: OSStatus) throws -> Bool {
        switch status {
        case errSecSuccess: return true
        case errSecItemNotFound: return false
        default: throw NativeDataOperationalProtectionError.unavailable
        }
    }
    static func keyBytes(_ data: Data?) throws -> Data {
        guard let data, data.count == 32 else { throw NativeDataOperationalProtectionError.unavailable }
        return data
    }
    /// After first unlock, as the data files: the nightly backup reads the delivery history on a locked device.
    static func attributes(for bytes: Data) -> [CFString: Any] {
        [kSecValueData: bytes, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
    }
    /// `kSecUseDataProtectionKeychain` makes macOS use the same Keychain as iOS. The legacy macOS Keychain ignores
    /// `kSecAttrAccessible` and would store the item with different semantics. A test store names its file Keychain
    /// for an add (`kSecUseKeychain`) and for a search (`kSecMatchSearchList`).
    func identity(_ registryStoreID: UUID, artifactID: UUID) -> [CFString: Any] {
        let identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service,
            kSecAttrAccount: registryStoreID.uuidString + "." + artifactID.uuidString,
            kSecAttrSynchronizable: false,
        ]
        return identity.merging(keychainQuery) { _, value in value }
    }
}
