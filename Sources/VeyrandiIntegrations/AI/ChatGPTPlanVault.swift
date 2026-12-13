import Foundation
import Security
import VeyrandiApplication

struct ChatGPTPlanRecord: Codable, Sendable {
    var handle: UUID
    var client: String
    var subject: String
    var label: String
    var access: String
    var refresh: String
    var idToken: String
    var scopes: [String]
    var expiry: Date

    var account: ChatGPTPlanAccount {
        .init(handle: handle, label: label, permitsUsage: scopes.contains("chatgpt.tokens.use.direct"))
    }
}

protocol ChatGPTPlanStorage: Sendable {
    func read(_ name: String) throws -> Data?
    func save(_ data: Data, as name: String) throws
}

struct ChatGPTPlanVault: ChatGPTPlanStorage {
    var namespace: UUID?

    func read(_ name: String) throws -> Data? {
        var query = identity(name)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw NativeAIFailure.keyStoreUnavailable }
        return data
    }

    func save(_ data: Data, as name: String) throws {
        let query = identity(name)
        let values: [CFString: Any] = [
            kSecValueData: data, kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound,
            SecItemAdd(query.merging(values) { _, value in value } as CFDictionary, nil) == errSecSuccess
        else { throw NativeAIFailure.keyStoreUnavailable }
    }

    private func identity(_ name: String) -> [CFString: Any] {
        let base = "dev.po4yka.veyrandi.chatgpt"
        return [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: namespace.map { base + "." + $0.uuidString } ?? base, kSecAttrAccount: name,
            kSecUseDataProtectionKeychain: true, kSecAttrSynchronizable: false,
        ]
    }
}
