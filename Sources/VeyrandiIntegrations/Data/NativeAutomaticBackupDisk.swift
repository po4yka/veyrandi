public import Foundation
import Security
public import VeyrandiApplication

public protocol NativeBackupCodeVault: Sendable {
    func save(_ code: NativeBackupRecoveryCode, id: UUID) async throws
    func code(id: UUID) async throws -> NativeBackupRecoveryCode?
    func remove(id: UUID) async throws
}

public actor NativeAutomaticBackupDisk: NativeAutomaticBackupStore {
    private let directory: URL
    private let codes: any NativeBackupCodeVault

    public init(directory: URL, codes: any NativeBackupCodeVault) {
        self.directory = directory; self.codes = codes
    }

    private var settingsURL: URL { directory.appending(path: "settings.json") }

    public func settings() throws -> NativeAutomaticBackupSettings {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return .init() }
        return try JSONDecoder().decode(NativeAutomaticBackupSettings.self, from: Data(contentsOf: settingsURL))
    }

    public func save(_ settings: NativeAutomaticBackupSettings) throws {
        try prepareDirectory()
        try JSONEncoder().encode(settings).write(to: settingsURL, options: Self.writeOptions)
    }

    public func backups() throws -> [NativeAutomaticBackup] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.compactMap { name -> NativeAutomaticBackup? in
            let parts = name.split(separator: "_")
            guard name.hasSuffix(".backup"), parts.count == 2, let millis = Int64(parts[0]),
                let id = UUID(uuidString: String(parts[1].dropLast(".backup".count)))
            else { return nil }
            return .init(
                id: id, createdAt: Date(timeIntervalSince1970: Double(millis) / 1000),
                url: directory.appending(path: name))
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    public func keep(_ backup: NativeProtectedBackup, at instant: Date) async throws -> NativeAutomaticBackup {
        try prepareDirectory()
        try await codes.save(backup.recoveryCode, id: backup.artifactID)
        let millis = Int64((instant.timeIntervalSince1970 * 1000).rounded())
        let url = directory.appending(path: "\(millis)_\(backup.artifactID.uuidString).backup")
        do {
            try backup.bytes.write(to: url, options: Self.writeOptions)
        } catch {
            try? await codes.remove(id: backup.artifactID)
            throw error
        }
        return .init(id: backup.artifactID, createdAt: Date(timeIntervalSince1970: Double(millis) / 1000), url: url)
    }

    public func recoveryCode(for id: UUID) async throws -> NativeBackupRecoveryCode? { try await codes.code(id: id) }

    public func remove(_ id: UUID) async throws {
        for backup in try backups() where backup.id == id { try FileManager.default.removeItem(at: backup.url) }
        try await codes.remove(id: id)
    }

    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
    }

    private static let writeOptions: Data.WritingOptions = [
        .atomic, .completeFileProtectionUntilFirstUserAuthentication,
    ]
}

public struct NativeBackupCodeKeychain: NativeBackupCodeVault {
    private let service = "dev.po4yka.veyrandi.automatic-backup.code"
    public init() {}

    private func query(_ id: UUID) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: id.uuidString,
            kSecUseDataProtectionKeychain: true,
        ]
    }

    public func save(_ code: NativeBackupRecoveryCode, id: UUID) throws {
        var item = query(id)
        item[kSecValueData] = code.keyMaterial
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        item[kSecAttrSynchronizable] = false
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw NativeBackupProtectionError.invalidRecoveryCode }
    }

    public func code(id: UUID) throws -> NativeBackupRecoveryCode? {
        var item = query(id)
        item[kSecReturnData] = true
        item[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(item as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw NativeBackupProtectionError.invalidRecoveryCode
        }
        return try NativeBackupRecoveryCode(keyMaterial: data)
    }

    public func remove(id: UUID) throws {
        let status = SecItemDelete(query(id) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NativeBackupProtectionError.invalidRecoveryCode
        }
    }
}

public actor NativeBackupCodeMemoryVault: NativeBackupCodeVault {
    private var values: [UUID: NativeBackupRecoveryCode] = [:]
    public init() {}
    public func save(_ code: NativeBackupRecoveryCode, id: UUID) { values[id] = code }
    public func code(id: UUID) -> NativeBackupRecoveryCode? { values[id] }
    public func remove(id: UUID) { values[id] = nil }
}
