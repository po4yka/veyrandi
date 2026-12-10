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
    private var removals: [UUID: Task<Void, any Error>] = [:]

    public init(directory: URL, codes: any NativeBackupCodeVault) {
        self.directory = directory; self.codes = codes
    }

    private var settingsURL: URL { directory.appending(path: "settings.json") }

    public func settings() throws -> NativeAutomaticBackupSettings {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return .init() }
        return try JSONDecoder().decode(NativeAutomaticBackupSettings.self, from: Data(contentsOf: settingsURL))
    }

    public func updateSettings(_ update: @Sendable (inout NativeAutomaticBackupSettings) -> Void) throws {
        try prepareDirectory()
        let file = settingsURL
        var failure: NSError?
        var outcome: Result<Void, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forMerging, error: &failure) { url in
            outcome = Result {
                var value = try settings()
                update(&value)
                try JSONEncoder().encode(value).write(to: url, options: Self.writeOptions)
            }
        }
        if let failure { throw failure }
        guard let outcome else { throw CocoaError(.fileWriteUnknown) }
        try outcome.get()
    }

    public func backups() async throws -> [NativeAutomaticBackup] {
        for pending in try entries(staged: true) { try await remove(pending.id) }
        return try entries(staged: false)
    }

    private func entries(staged: Bool) throws -> [NativeAutomaticBackup] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return names.compactMap { item -> NativeAutomaticBackup? in
            guard item.hasSuffix(".deleting") == staged else { return nil }
            let name = staged ? String(item.dropLast(".deleting".count)) : item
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
            do {
                try await codes.remove(id: backup.artifactID)
            } catch {
                NativeFailureLog.record("automatic backup code cleanup", error)
            }
            throw error
        }
        return .init(id: backup.artifactID, createdAt: Date(timeIntervalSince1970: Double(millis) / 1000), url: url)
    }

    public func recoveryCode(for id: UUID) async throws -> NativeBackupRecoveryCode? { try await codes.code(id: id) }

    public func remove(_ id: UUID) async throws {
        if let running = removals[id] { return try await running.value }
        let task = Task { try await finishRemoval(id) }
        removals[id] = task
        defer { removals[id] = nil }
        try await task.value
    }

    private func finishRemoval(_ id: UUID) async throws {
        let active = try entries(staged: false).filter { $0.id == id }
        let pending = try entries(staged: true).filter { $0.id == id }
        guard let backup = (active + pending).first else { return }
        guard active.count + pending.count == 1 else { throw NativeBackupProtectionError.invalidEnvelope }
        let staged = backup.url.appendingPathExtension("deleting")
        let source = pending.isEmpty ? backup.url : staged
        let values = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard values.isRegularFile == true, values.isSymbolicLink == false else {
            throw NativeBackupProtectionError.invalidEnvelope
        }
        if pending.isEmpty { try FileManager.default.moveItem(at: source, to: staged) }
        do {
            try await codes.remove(id: id)
        } catch {
            if try await codes.code(id: id) != nil {
                try FileManager.default.moveItem(at: staged, to: backup.url)
                throw error
            }
        }
        try FileManager.default.removeItem(at: staged)
    }

    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var folder = directory
        try folder.setResourceValues(values)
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
