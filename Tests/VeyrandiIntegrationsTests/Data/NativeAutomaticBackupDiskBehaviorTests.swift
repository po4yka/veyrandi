import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

/// A vault whose save always fails, to show that no backup file appears without its code.
private actor RefusingVault: NativeBackupCodeVault {
    func save(_ code: NativeBackupRecoveryCode, id: UUID) throws {
        throw NativeBackupProtectionError.invalidRecoveryCode
    }
    func code(id: UUID) -> NativeBackupRecoveryCode? { nil }
    func remove(id: UUID) {}
}

/// A vault that records the identities it removed.
private actor RecordingVault: NativeBackupCodeVault {
    private(set) var removed: [UUID] = []
    private var values: [UUID: NativeBackupRecoveryCode] = [:]
    func save(_ code: NativeBackupRecoveryCode, id: UUID) { values[id] = code }
    func code(id: UUID) -> NativeBackupRecoveryCode? { values[id] }
    func remove(id: UUID) { removed.append(id); values[id] = nil }
}

@Suite("Automatic backup files on disk")
struct NativeAutomaticBackupDiskBehaviorTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "auto-backup-\(UUID().uuidString)")

    private func sealed(_ text: String = "synthetic sealed bytes") throws -> NativeProtectedBackup {
        .init(
            artifactID: UUID(), bytes: Data(text.utf8),
            recoveryCode: try NativeBackupRecoveryCode(keyMaterial: Data((0..<32).map { UInt8($0) })))
    }

    @Test("Without a settings file the defaults apply, and a corrupt settings file is an error")
    func settingsDefaultsAndCorruption() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: NativeBackupCodeMemoryVault())
        #expect(try await disk.settings() == .init())
        #expect(try await disk.backups().isEmpty)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "settings.json"))
        await #expect(throws: (any Error).self) { try await disk.settings() }
    }

    @Test("Backups list newest first and ignore files that are not backups of this app")
    func listingOrderAndFilter() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: NativeBackupCodeMemoryVault())
        let old = try await disk.keep(try sealed("old"), at: Date(timeIntervalSince1970: 1_000))
        let new = try await disk.keep(try sealed("new"), at: Date(timeIntervalSince1970: 2_000.5))
        try await disk.save(.init(enabled: true, lastBackup: nil))
        for junk in [
            "notes.txt", "abc_\(UUID().uuidString).backup", "1000_not-a-uuid.backup",
            "1000_\(UUID().uuidString).bak", "1_2_\(UUID().uuidString).backup",
        ] {
            try Data("x".utf8).write(to: directory.appending(path: junk))
        }
        let listed = try await disk.backups()
        #expect(listed.map(\.id) == [new.id, old.id])
        #expect(new.createdAt == Date(timeIntervalSince1970: 2_000.5))
        #expect(listed.first?.url.lastPathComponent == "2000500_\(new.id.uuidString).backup")
    }

    @Test("A code that cannot be saved leaves no backup file")
    func codeFailureLeavesNoFile() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: RefusingVault())
        await #expect(throws: NativeBackupProtectionError.invalidRecoveryCode) {
            try await disk.keep(try sealed(), at: Date(timeIntervalSince1970: 5))
        }
        #expect(try await disk.backups().isEmpty)
    }

    @Test("A failed file write removes the code that was saved first")
    func writeFailureRemovesCode() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = RecordingVault()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: vault)
        let backup = try sealed()
        let blocker = directory.appending(path: "7000_\(backup.artifactID.uuidString).backup")
        try FileManager.default.createDirectory(at: blocker, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: blocker.appending(path: "inside"))
        await #expect(throws: (any Error).self) { try await disk.keep(backup, at: Date(timeIntervalSince1970: 7)) }
        #expect(await vault.removed == [backup.artifactID])
        #expect(try await disk.recoveryCode(for: backup.artifactID) == nil)
    }

    @Test("Removing one backup keeps the others and an unknown identity is harmless")
    func removeOnlyThatBackup() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = NativeBackupCodeMemoryVault()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: vault)
        let first = try await disk.keep(try sealed("a"), at: Date(timeIntervalSince1970: 1))
        let second = try await disk.keep(try sealed("b"), at: Date(timeIntervalSince1970: 2))
        try await disk.remove(first.id)
        try await disk.remove(UUID())
        #expect(try await disk.backups().map(\.id) == [second.id])
        #expect(try await disk.recoveryCode(for: second.id) != nil)
        #expect(try await disk.recoveryCode(for: first.id) == nil)
    }

    @Test("The memory vault keeps, returns, and forgets codes by identity")
    func memoryVault() async throws {
        let vault = NativeBackupCodeMemoryVault()
        let id = UUID()
        let code = try sealed().recoveryCode
        #expect(await vault.code(id: id) == nil)
        await vault.save(code, id: id)
        #expect(await vault.code(id: id) == code)
        await vault.remove(id: id)
        #expect(await vault.code(id: id) == nil)
    }
}
