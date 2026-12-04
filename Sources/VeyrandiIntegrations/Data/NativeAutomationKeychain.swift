import Foundation
import Security
public import VeyrandiApplication

public enum NativeAutomationKeychain {
    public static let seal = NativeAutomationSeal { try key() }

    private static var identity: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword, kSecAttrService: "dev.po4yka.veyrandi.automation-seal",
            kSecAttrAccount: "key", kSecAttrSynchronizable: false, kSecUseDataProtectionKeychain: true,
        ]
    }

    private static func key(createIfMissing: Bool = true) throws -> Data {
        var query = identity
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let stored = result as? Data { return stored }
        guard status == errSecItemNotFound, createIfMissing else { throw NativeAutomationSealError.unavailable }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw NativeAutomationSealError.unavailable
        }
        var item = identity
        item[kSecValueData] = Data(bytes)
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        switch SecItemAdd(item as CFDictionary, nil) {
        case errSecSuccess: return Data(bytes)
        case errSecDuplicateItem: return try key(createIfMissing: false)
        default: throw NativeAutomationSealError.unavailable
        }
    }
}
