import Foundation
import Security
import VeyrandiApplication
import VeyrandiCore

public actor FXKeychainCredentials: FXCredentialStore {
    private let service: String
    private let dataProtection: Bool
    public init(service: String = "dev.po4yka.veyrandi.exchange.user-credentials") throws {
        try self.init(service: service, dataProtection: true)
    }
    /// An unsigned macOS test host has no Keychain entitlement, so tests turn the data protection Keychain off.
    init(service: String, dataProtection: Bool) throws {
        guard !service.isEmpty, service.count <= 200 else { throw FXError.invalidRequest }
        self.service = service; self.dataProtection = dataProtection
    }
    public func credential(for source: FXSource) throws -> String? {
        var query = identity(source)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard try Self.found(status) else { return nil }
        return try Self.token(result as? Data)
    }
    public func save(_ credential: String, for source: FXSource) throws {
        guard !credential.isEmpty, credential.count <= 512,
            credential.utf8.allSatisfy({ (33...126).contains($0) })
        else { throw FXError.invalidRequest }
        let attributes = Self.attributes(for: credential)
        let status = SecItemUpdate(identity(source) as CFDictionary, attributes as CFDictionary)
        if !(try Self.found(status)) {
            let item = identity(source).merging(attributes) { _, value in value }
            guard try Self.found(SecItemAdd(item as CFDictionary, nil)) else {
                throw FXError.credentialStoreUnavailable
            }
        }
    }
    public func remove(for source: FXSource) throws {
        _ = try Self.found(SecItemDelete(identity(source) as CFDictionary))
    }
    /// Maps a Keychain status: true for success, false for no item, and a store error for every other status.
    static func found(_ status: OSStatus) throws -> Bool {
        switch status {
        case errSecSuccess: return true
        case errSecItemNotFound: return false
        default: throw FXError.credentialStoreUnavailable
        }
    }
    /// A stored item that is missing or not UTF-8 is a damaged store, not a rejected key.
    static func token(_ data: Data?) throws -> String {
        guard let data, let token = String(data: data, encoding: .utf8) else {
            throw FXError.credentialStoreUnavailable
        }
        return token
    }
    static func attributes(for credential: String) -> [CFString: Any] {
        [
            kSecValueData: Data(credential.utf8),
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
    }
    /// `kSecUseDataProtectionKeychain` makes macOS use the same Keychain as iOS. The legacy macOS Keychain ignores
    /// `kSecAttrAccessible` and would store the item with different semantics.
    nonisolated func identity(_ source: FXSource) -> [CFString: Any] {
        var identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: source.rawValue,
            kSecAttrSynchronizable: false,
        ]
        if dataProtection { identity[kSecUseDataProtectionKeychain] = true }
        return identity
    }
}
