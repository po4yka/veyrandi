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
        try await disk.save(.init(enabled: true, lastBackup: Date(timeIntervalSince1970: 1_000)))
        let reopened = NativeAutomaticBackupDisk(directory: directory, codes: vault)
        #expect(try await reopened.backups() == [kept])
        #expect(try Data(contentsOf: kept.url) == sealed.bytes)
        #expect(try await reopened.recoveryCode(for: kept.id) == sealed.recoveryCode)
        #expect(try await reopened.settings() == .init(enabled: true, lastBackup: Date(timeIntervalSince1970: 1_000)))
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
}
