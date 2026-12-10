public import Foundation
import Security
public import VeyrandiApplication

public struct NativeAutomationKeychain: Sendable {
    public static let device = Self { [kSecUseDataProtectionKeychain: true] }

    private let scope: @Sendable () throws -> [CFString: Any]

    init(scope: @escaping @Sendable () throws -> [CFString: Any]) {
        self.scope = scope
    }

    public var seal: NativeAutomationSeal {
        NativeAutomationSeal(
            key: { try key() },
            generation: .init(
                read: { try read("grants-generation").map(Self.number) ?? 0 },
                write: { try write(withUnsafeBytes(of: $0.bigEndian) { Data($0) }, to: "grants-generation") }))
    }

    public func saveRegistration(_ token: String, for grant: UUID) throws {
        try write(Data(token.utf8), to: registration(grant))
    }

    public func registeredToken(for grant: UUID) throws -> String? {
        try read(registration(grant)).flatMap { String(data: $0, encoding: .utf8) }
    }

    public func removeRegistration(for grant: UUID) throws {
        let status = try SecItemDelete(identity(registration(grant)) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NativeAutomationSealError.unavailable
        }
    }

    private func registration(_ grant: UUID) -> String { "agent-registration." + grant.uuidString }

    private func identity(_ account: String) throws -> [CFString: Any] {
        try scope().merging(
            [
                kSecClass: kSecClassGenericPassword, kSecAttrService: "dev.po4yka.veyrandi.automation-seal",
                kSecAttrAccount: account, kSecAttrSynchronizable: false,
            ]
        ) { _, identity in identity }
    }

    private static func number(_ data: Data) -> UInt64 { data.reduce(0) { $0 << 8 | UInt64($1) } }

    private func read(_ account: String) throws -> Data? {
        var query = try identity(account)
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

    private func add(_ data: Data, to account: String) throws -> OSStatus {
        var item = try identity(account)
        item[kSecValueData] = data
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil)
    }

    private func write(_ data: Data, to account: String) throws {
        var status = try SecItemUpdate(identity(account) as CFDictionary, [kSecValueData: data] as CFDictionary)
        if status == errSecItemNotFound {
            status = try add(data, to: account)
            if status == errSecDuplicateItem {
                status = try SecItemUpdate(identity(account) as CFDictionary, [kSecValueData: data] as CFDictionary)
            }
        }
        guard status == errSecSuccess else { throw NativeAutomationSealError.unavailable }
    }

    private func key() throws -> Data {
        if let stored = try read("key") { return stored }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw NativeAutomationSealError.unavailable
        }
        switch try add(Data(bytes), to: "key") {
        case errSecSuccess: return Data(bytes)
        case errSecDuplicateItem:
            guard let stored = try read("key") else { throw NativeAutomationSealError.unavailable }
            return stored
        default: throw NativeAutomationSealError.unavailable
        }
    }
}
