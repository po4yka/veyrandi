import CostOfLifeApplication
import CostOfLifeCore
import Foundation
import Security

public actor FXKeychainCredentials: FXCredentialStore {
    private let service: String
    public init(service: String = "dev.po4yka.costoflife.exchange.user-credentials") throws {
        guard !service.isEmpty, service.count <= 200 else { throw FXError.invalidRequest }; self.service = service
    }
    public func credential(for source: FXSource) throws -> String? {
        var query = identity(source)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
            let token = String(data: data, encoding: .utf8)
        else { throw FXError.unauthorized }
        return token
    }
    public func save(_ credential: String, for source: FXSource) throws {
        guard !credential.isEmpty, credential.count <= 512,
            credential.utf8.allSatisfy({ (33...126).contains($0) })
        else { throw FXError.invalidRequest }
        let attributes: [CFString: Any] = [
            kSecValueData: Data(credential.utf8),
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let status = SecItemUpdate(identity(source) as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            let item = identity(source).merging(attributes) { _, value in value }
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw FXError.unauthorized }
        } else if status != errSecSuccess {
            throw FXError.unauthorized
        }
    }
    public func remove(for source: FXSource) throws {
        let status = SecItemDelete(identity(source) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw FXError.unauthorized }
    }
    private func identity(_ source: FXSource) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: source.rawValue,
            kSecAttrSynchronizable: false,
        ]
    }
}
