public import Foundation
import Security
public import VeyrandiApplication

public enum NativeAutomationKeychain {
    public static let seal = NativeAutomationSeal(
        key: { try key() },
        generation: .init(
            read: { try read("grants-generation").map(number) ?? 0 },
            write: { try write(withUnsafeBytes(of: $0.bigEndian) { Data($0) }, to: "grants-generation") }))

    public static func saveRegistration(_ token: String, for grant: UUID) throws {
        try write(Data(token.utf8), to: registration(grant))
    }

    public static func registeredToken(for grant: UUID) throws -> String? {
        try read(registration(grant)).flatMap { String(data: $0, encoding: .utf8) }
    }

    public static func removeRegistration(for grant: UUID) throws {
        let status = SecItemDelete(identity(registration(grant)) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NativeAutomationSealError.unavailable
        }
    }

    private static func registration(_ grant: UUID) -> String { "agent-registration." + grant.uuidString }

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
        if status == errSecItemNotFound {
            status = add(data, to: account)
            if status == errSecDuplicateItem {
                status = SecItemUpdate(identity(account) as CFDictionary, [kSecValueData: data] as CFDictionary)
            }
        }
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
