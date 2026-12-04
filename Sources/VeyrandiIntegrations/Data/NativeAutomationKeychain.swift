import Foundation
import Security
public import VeyrandiApplication

public enum NativeAutomationKeychain {
    public static let seal = NativeAutomationSeal(
        key: { try key() },
        generation: .init(
            read: { try read("grants-generation").map(number) ?? 0 },
            write: { try write(withUnsafeBytes(of: $0.bigEndian) { Data($0) }, to: "grants-generation") }))

    private static func identity(_ account: String) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword, kSecAttrService: "dev.po4yka.veyrandi.automation-seal",
            kSecAttrAccount: account, kSecAttrSynchronizable: false, kSecUseDataProtectionKeychain: true,
        ]
    }

    private static func number(_ data: Data) -> UInt64 { data.reduce(0) { $0 << 8 | UInt64($1) } }

    private static func read(_ account: String) throws -> Data? {
        var query = identity(account)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        switch SecItemCopyMatching(query as CFDictionary, &result) {
        case errSecSuccess:
            guard let data = result as? Data else { throw NativeAutomationSealError.unavailable }
            return data
        case errSecItemNotFound: return nil
        default: throw NativeAutomationSealError.unavailable
        }
    }

    private static func add(_ data: Data, to account: String) -> OSStatus {
        var item = identity(account)
        item[kSecValueData] = data
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil)
    }

    private static func write(_ data: Data, to account: String) throws {
        var status = SecItemUpdate(identity(account) as CFDictionary, [kSecValueData: data] as CFDictionary)
        if status == errSecItemNotFound { status = add(data, to: account) }
        guard status == errSecSuccess else { throw NativeAutomationSealError.unavailable }
    }

    private static func key() throws -> Data {
        if let stored = try read("key") { return stored }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw NativeAutomationSealError.unavailable
        }
        switch add(Data(bytes), to: "key") {
        case errSecSuccess: return Data(bytes)
        case errSecDuplicateItem:
            guard let stored = try read("key") else { throw NativeAutomationSealError.unavailable }
            return stored
        default: throw NativeAutomationSealError.unavailable
        }
    }
}
