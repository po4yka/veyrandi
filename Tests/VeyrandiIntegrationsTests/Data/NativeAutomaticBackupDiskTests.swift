import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

struct NativeAutomaticBackupDiskTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "auto-backup-\(UUID().uuidString)")

    private func backup() throws -> NativeProtectedBackup {
        var bytes = Data(count: 32)
        for index in bytes.indices { bytes[index] = UInt8.random(in: 0...255) }
        return .init(
            artifactID: UUID(), bytes: Data("synthetic sealed bytes".utf8),
            recoveryCode: try NativeBackupRecoveryCode(keyMaterial: bytes))
    }

    @Test func aKeptBackupSurvivesAReopenWithItsCodeOutsideTheFile() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = NativeBackupCodeMemoryVault()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: vault)
        let sealed = try backup()
        let kept = try await disk.keep(sealed, at: Date(timeIntervalSince1970: 1_000))
        try await disk.updateSettings {
            $0.enabled = true
            $0.lastBackup = Date(timeIntervalSince1970: 1_000)
        }
        let reopened = NativeAutomaticBackupDisk(directory: directory, codes: vault)
        #expect(try await reopened.backups() == [kept])
        #expect(try Data(contentsOf: kept.url) == sealed.bytes)
        #expect(try await reopened.recoveryCode(for: kept.id) == sealed.recoveryCode)
        #expect(try await reopened.settings() == .init(enabled: true, lastBackup: Date(timeIntervalSince1970: 1_000)))
        #expect(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        for name in files {
            let contents = try Data(contentsOf: directory.appending(path: name))
            #expect(contents.range(of: Data(sealed.recoveryCode.displayText.utf8)) == nil)
        }
    }

    @Test func removeDeletesTheFileAndTheCode() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: NativeBackupCodeMemoryVault())
        let kept = try await disk.keep(try backup(), at: Date())
        try await disk.remove(kept.id)
        #expect(try await disk.backups().isEmpty)
        #expect(try await disk.recoveryCode(for: kept.id) == nil)
        #expect(!FileManager.default.fileExists(atPath: kept.url.path))
    }
    @Test func confirmedDeletionUsesOnlyTheReviewedBackupFile() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = NativeExportedBackupDisk()
        let protection = CryptoKitNativeBackupProtection()
        let selectedURL = directory.appending(path: "renamed.backup")
        let untouched = directory.appending(path: "another.backup")
        let original = try protection.seal(Data("synthetic first".utf8)).bytes
        let replacement = try protection.seal(Data("synthetic second".utf8)).bytes
        try original.write(to: selectedURL)
        try replacement.write(to: untouched)
        let selection = try await files.select(selectedURL)
        #expect(try Data(contentsOf: selectedURL) == original)
        try replacement.write(to: selectedURL)
        await #expect(throws: NativeBackupProtectionError.invalidEnvelope) { try await files.remove(selection) }
        #expect(try Data(contentsOf: selectedURL) == replacement)
        try await files.remove(files.select(selectedURL))
        #expect(!FileManager.default.fileExists(atPath: selectedURL.path))
        #expect(try Data(contentsOf: untouched) == replacement)
        try Data("ordinary document".utf8).write(to: selectedURL)
        await #expect(throws: NativeBackupProtectionError.invalidEnvelope) { try await files.select(selectedURL) }
        #expect(try Data(contentsOf: selectedURL) == Data("ordinary document".utf8))
    }

    @Test(arguments: [false, true])
    func openingTheDirectoryFinishesAnInterruptedConfirmedRemoval(keyAlreadyRemoved: Bool) async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let codes = NativeBackupCodeMemoryVault()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: codes)
        let first = try await disk.keep(try backup(), at: Date(timeIntervalSince1970: 1))
        let other = try await disk.keep(try backup(), at: Date(timeIntervalSince1970: 2))
        let staged = first.url.appendingPathExtension("deleting")
        try FileManager.default.moveItem(at: first.url, to: staged)
        if keyAlreadyRemoved { await codes.remove(id: first.id) }
        let reopened = NativeAutomaticBackupDisk(directory: directory, codes: codes)
        #expect(try await reopened.backups() == [other])
        #expect(!FileManager.default.fileExists(atPath: staged.path))
        #expect(await codes.code(id: first.id) == nil)
        #expect(await codes.code(id: other.id) != nil)
    }

    @Test func failureToStageAFileKeepsItsOriginalAndKey() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let codes = NativeBackupCodeMemoryVault()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: codes)
        let sealed = try backup()
        let kept = try await disk.keep(sealed, at: Date())
        try FileManager.default.createDirectory(
            at: kept.url.appendingPathExtension("deleting"), withIntermediateDirectories: false)
        await #expect(throws: NativeBackupProtectionError.invalidEnvelope) { try await disk.remove(kept.id) }
        #expect(try Data(contentsOf: kept.url) == sealed.bytes)
        #expect(await codes.code(id: kept.id) == sealed.recoveryCode)
    }

    @Test func keychainFailureLeavesTheSelectedFileAvailableForRetry() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let codes = RefusingFirstCodeRemoval()
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: codes)
        let sealed = try backup()
        let kept = try await disk.keep(sealed, at: Date())
        await #expect(throws: NativeBackupProtectionError.invalidRecoveryCode) { try await disk.remove(kept.id) }
        #expect(try await disk.backups() == [kept])
        #expect(await codes.code(id: kept.id) == sealed.recoveryCode)
        try await disk.remove(kept.id)
        #expect(try await disk.backups().isEmpty)
        #expect(await codes.code(id: kept.id) == nil)
    }

    @Test func aDirectoryWithABackupNameCannotBeRemoved() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let disk = NativeAutomaticBackupDisk(directory: directory, codes: NativeBackupCodeMemoryVault())
        let kept = try await disk.keep(try backup(), at: Date())
        try FileManager.default.removeItem(at: kept.url)
        try FileManager.default.createDirectory(at: kept.url, withIntermediateDirectories: false)
        let document = kept.url.appending(path: "synthetic-document")
        try Data([1]).write(to: document)
        await #expect(throws: NativeBackupProtectionError.invalidEnvelope) { try await disk.remove(kept.id) }
        #expect(try Data(contentsOf: document) == Data([1]))
    }

}

private actor RefusingFirstCodeRemoval: NativeBackupCodeVault {
    private let vault = NativeBackupCodeMemoryVault()
    private var failOnce = true

    func save(_ code: NativeBackupRecoveryCode, id: UUID) async { await vault.save(code, id: id) }
    func code(id: UUID) async -> NativeBackupRecoveryCode? { await vault.code(id: id) }

    func remove(id: UUID) async throws {
        if failOnce {
            failOnce = false
            throw NativeBackupProtectionError.invalidRecoveryCode
        }
        await vault.remove(id: id)
    }
}
