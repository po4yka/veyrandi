import Foundation
import Security
import VeyrandiApplication
import VeyrandiCore

public actor FXKeychainCredentials: FXCredentialStore {
    private let service: String
    #if os(macOS)
        /// The file Keychain of a test store; nil selects the data protection Keychain.
        private let fileKeychain: SecKeychain?
    #endif
    public init(service: String = "dev.po4yka.veyrandi.exchange.user-credentials") throws {
        self.service = try Self.validated(service)
        #if os(macOS)
            fileKeychain = nil
        #endif
    }
    #if os(macOS)
        /// Keeps every item in `fileKeychain`. An unsigned macOS test host has no data protection Keychain
        /// entitlement, and the login Keychain belongs to the host user, so tests pass a temporary file Keychain.
        init(service: String, fileKeychain: sending SecKeychain) throws {
            self.service = try Self.validated(service)
            self.fileKeychain = fileKeychain
        }
    #endif
    private static func validated(_ service: String) throws -> String {
        guard !service.isEmpty, service.count <= 200 else { throw FXError.invalidRequest }
        return service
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
    /// `kSecAttrAccessible` and would store the item with different semantics. A test store names its file Keychain
    /// for an add (`kSecUseKeychain`) and for a search (`kSecMatchSearchList`).
    func identity(_ source: FXSource) -> [CFString: Any] {
        var identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: source.rawValue,
            kSecAttrSynchronizable: false,
        ]
        #if os(macOS)
            if let fileKeychain {
                identity[kSecUseKeychain] = fileKeychain
                identity[kSecMatchSearchList] = [fileKeychain]
                return identity
            }
        #endif
        identity[kSecUseDataProtectionKeychain] = true
        return identity
    }
}
