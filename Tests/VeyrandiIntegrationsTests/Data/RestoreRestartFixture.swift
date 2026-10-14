import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct RestoreRestartFixture {
    let disk: DataDeliveryFixture
    let source: FinancialEngineRead
    let owner: LocalIdentity
    let backup: NativeProtectedBackup
    let review: NativeReviewedLocalRestore
    static func make() async throws -> Self {
        let disk = try await DataDeliveryFixture.make()
        let source = disk.archive.books[0].source
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic restore owner")
        let backup = try CryptoKitNativeBackupProtection().seal(NativeDataArchiveEncoder().encode(disk.archive))
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: disk.root, currentLedgerURL: disk.root.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner)
        return try await .init(
            disk: disk, source: source, owner: owner, backup: backup,
            review: .prepare(
                archive: disk.archive, registry: registry.read(), authority: .selectedBook(source.basis),
                names: ["Protected destination 92387"]))
    }
    func registry(
        allowsSave: Bool = true, observer: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) throws -> SwiftDataLocalDataRegistry {
        try .init(
            rootURL: disk.root, currentLedgerURL: disk.root.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner, storageAllowsSave: allowsSave,
            commitObserver: observer)
    }
    func service(_ registry: SwiftDataLocalDataRegistry) -> NativeLocalRestoreRecovery {
        .init(
            store: registry, encoding: NativeLocalRestoreIntentCodec(), archives: NativeDataArchiveEncoder(),
            backup: CryptoKitNativeBackupProtection(), protection: CryptoKitRestoreIntentProtection())
    }
    func retain(_ registry: SwiftDataLocalDataRegistry) async throws -> NativeProtectedLocalRestore {
        try await service(registry).retain(
            opened: .init(artifactID: backup.artifactID, ciphertext: backup.bytes, archive: disk.archive),
            review: review, recoveryCode: backup.recoveryCode)
    }
}
enum RestoreRestartFault: Error { case beforeSave, lostAcknowledgement }
