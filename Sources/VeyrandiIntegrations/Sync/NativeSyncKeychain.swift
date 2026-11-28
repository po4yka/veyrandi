import Foundation
import Security
public import VeyrandiApplication
public import VeyrandiCore

public actor NativeSyncKeychain: NativeSyncKeyStore {
    private let service: String
    private let keychainQuery: [CFString: Any]

    public init(service: String = "dev.po4yka.veyrandi.sync") {
        self.service = service
        keychainQuery = [kSecUseDataProtectionKeychain: true]
    }

    #if os(macOS)
        init(service: String, fileKeychain: sending SecKeychain) {
            self.service = service
            keychainQuery = [kSecUseKeychain: fileKeychain, kSecMatchSearchList: [fileKeychain]]
        }
    #endif

    public func key(spaceID: SpaceID) throws -> NativeSyncKey? {
        try read(account(spaceID, "key")).map(NativeSyncKey.init(bytes:))
    }

    public func kit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit? {
        try read(account(spaceID, "kit")).map { try NativeSyncRecoveryKit(spaceID: spaceID, code: $0) }
    }

    public func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) throws {
        let kitAccount = account(kit.spaceID, "kit")
        let previous = try read(kitAccount)
        try write(kit.code, account: kitAccount)
        do { try write(key.bytes, account: account(kit.spaceID, "key")) } catch {
            if let previous {
                do {
                    try write(previous, account: kitAccount)
                } catch let restoreError {
                    NativeFailureLog.record("sync kit rollback", restoreError)
                }
            } else {
                _ = SecItemDelete(identity(kitAccount) as CFDictionary)
            }
            throw error
        }
    }

    public func epochKeys(spaceID: SpaceID) throws -> [Int: NativeSyncKey] {
        guard let data = try read(account(spaceID, "epochs")) else { return [:] }
        let stored: [Int: Data]
        do {
            stored = try JSONDecoder().decode([Int: Data].self, from: data)
        } catch {
            throw NativeSyncError.missingKey
        }
        return try stored.mapValues(NativeSyncKey.init(bytes:))
    }

    public func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) throws {
        var stored = try epochKeys(spaceID: spaceID).mapValues(\.bytes)
        stored[epoch] = key.bytes
        try write(try JSONEncoder().encode(stored), account: account(spaceID, "epochs"))
    }

    public func remove(spaceID: SpaceID) throws {
        for part in ["key", "kit", "epochs"] {
            let status = SecItemDelete(identity(account(spaceID, part)) as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw NativeSyncError.missingKey }
        }
    }

    private func account(_ spaceID: SpaceID, _ part: String) -> String { spaceID.rawValue.uuidString + "." + part }

    private func read(_ account: String) throws -> Data? {
        var query = identity(account)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        switch SecItemCopyMatching(query as CFDictionary, &result) {
        case errSecSuccess: return result as? Data
        case errSecItemNotFound: return nil
        default: throw NativeSyncError.missingKey
        }
    }

    private func write(_ bytes: Data, account: String) throws {
        let attributes: [CFString: Any] = [
            kSecValueData: bytes, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemAdd(identity(account).merging(attributes) { _, value in value } as CFDictionary, nil)
        if status == errSecDuplicateItem {
            status = SecItemUpdate(identity(account) as CFDictionary, attributes as CFDictionary)
        }
        guard status == errSecSuccess else { throw NativeSyncError.missingKey }
    }

    private func identity(_ account: String) -> [CFString: Any] {
        let identity: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account,
            kSecAttrSynchronizable: false,
        ]
        return identity.merging(keychainQuery) { _, value in value }
    }
}
