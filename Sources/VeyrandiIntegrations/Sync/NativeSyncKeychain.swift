import Foundation
import Security
public import VeyrandiApplication
public import VeyrandiCore

public actor NativeSyncKeychain: NativeSyncKeyStore {
    private static let vaultLock = NSLock()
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

    public func vault(spaceID: SpaceID) throws -> NativeSyncVault? {
        try Self.vaultLock.withLock {
            try readSlots(spaceID).max { $0.vault.isOlder(than: $1.vault) }?.vault
        }
    }

    public func write(_ vault: NativeSyncVault) throws {
        try Self.vaultLock.withLock {
            let current = try readSlots(vault.spaceID).max { $0.vault.isOlder(than: $1.vault) }
            let next = try vault.written(over: current?.vault)
            let target = current?.slot == 0 ? 1 : 0
            try write(try JSONEncoder().encode(next), account: account(vault.spaceID, "item.\(target)"))
            try delete(account(vault.spaceID, "item.\(1 - target)"))
        }
    }

    public func removeVault(spaceID: SpaceID) throws {
        try Self.vaultLock.withLock {
            for slot in 0...1 { try delete(account(spaceID, "item.\(slot)")) }
        }
    }

    public func grantKey(spaceID: SpaceID) throws -> NativeSyncGrantKey? {
        try read(account(spaceID, "grant")).map(NativeSyncGrantKey.init(privateKey:))
    }

    public func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) throws {
        try write(key.privateKey, account: account(spaceID, "grant"))
    }

    public func removeGrantKey(spaceID: SpaceID) throws { try delete(account(spaceID, "grant")) }

    public func pendingRemoval(spaceID: SpaceID) throws -> NativeSyncPendingRemoval? {
        guard let data = try read(account(spaceID, "removal")) else { return nil }
        let removal = try JSONDecoder().decode(NativeSyncPendingRemoval.self, from: data)
        guard removal.format == NativeSyncPendingRemoval.format else { throw NativeSyncError.damaged }
        return removal
    }

    public func savePendingRemoval(_ removal: NativeSyncPendingRemoval, spaceID: SpaceID) throws {
        try write(try JSONEncoder().encode(removal), account: account(spaceID, "removal"))
    }

    public func removePendingRemoval(spaceID: SpaceID) throws { try delete(account(spaceID, "removal")) }

    func slots(_ spaceID: SpaceID) throws -> [(slot: Int, vault: NativeSyncVault)] {
        try Self.vaultLock.withLock { try readSlots(spaceID) }
    }

    private func readSlots(_ spaceID: SpaceID) throws -> [(slot: Int, vault: NativeSyncVault)] {
        var unreadable = false
        var slots: [(slot: Int, vault: NativeSyncVault)] = []
        for slot in 0...1 {
            guard let data = try read(account(spaceID, "item.\(slot)")) else { continue }
            let vault: NativeSyncVault
            do {
                vault = try JSONDecoder().decode(NativeSyncVault.self, from: data)
            } catch {
                unreadable = true
                continue
            }
            guard vault.format == NativeSyncVault.format, vault.spaceID == spaceID else {
                unreadable = true
                continue
            }
            slots.append((slot, vault))
        }
        if slots.isEmpty && unreadable { throw NativeSyncError.missingKey }
        return slots
    }

    func writeSlot(_ vault: NativeSyncVault, slot: Int) throws {
        try write(try JSONEncoder().encode(vault), account: account(vault.spaceID, "item.\(slot)"))
    }

    func isSynchronizable(_ spaceID: SpaceID) -> Bool {
        var query = identity(account(spaceID, "item.0"))
        query[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
        query[kSecReturnAttributes] = true
        query[kSecMatchLimit] = kSecMatchLimitAll
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
            let items = result as? [[CFString: Any]]
        else { return false }
        return items.contains { ($0[kSecAttrSynchronizable] as? Bool) == true }
    }

    private func delete(_ account: String) throws {
        let status = SecItemDelete(identity(account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw NativeSyncError.missingKey }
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
