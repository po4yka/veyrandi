import Foundation
import Security
public import VeyrandiApplication
public import VeyrandiCore

public actor FXKeychainCredentials: FXCredentialStore {
    private let service: String
    private let keychainQuery: [CFString: Any]
    public init(service: String = "dev.po4yka.veyrandi.exchange.user-credentials") throws {
        self.service = try Self.validated(service)
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }
    #if os(macOS)
        init(service: String, fileKeychain: sending SecKeychain) throws {
            self.service = try Self.validated(service)
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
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
    static func found(_ status: OSStatus) throws -> Bool {
        switch status {
        case errSecSuccess: return true
        case errSecItemNotFound: return false
        default: throw FXError.credentialStoreUnavailable
        }
    }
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
    func identity(_ source: FXSource) -> [CFString: Any] {
        let identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: source.rawValue,
            kSecAttrSynchronizable: false,
        ]
        return identity.merging(keychainQuery) { _, value in value }
    }
}
