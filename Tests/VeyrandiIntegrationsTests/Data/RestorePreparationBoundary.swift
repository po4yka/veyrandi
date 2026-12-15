import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

extension NativeRestorePreparationAbandonmentTests {
    func backupFile(_ fixture: RestoreRestartFixture) throws -> URL {
        let file = fixture.disk.root.appending(path: "original.backup")
        try fixture.backup.bytes.write(to: file, options: .atomic)
        return file
    }
    func makeSession(
        _ fixture: RestoreRestartFixture, registry: any NativeLocalDataRegistry,
        store: ObservedRestorePreparationStore,
        onAccepted: @escaping @MainActor (NativeLocalRegistryRead) async -> Void = { _ in }
    ) throws -> NativeDataRestoreSession {
        let source: @Sendable (SpaceID) async throws -> FinancialEngineRead = { spaceID in
            try await SwiftDataLedgerRepository(
                storeURL: fixture.disk.root.appending(path: "ledger.sqlite"),
                spaceID: fixture.source.basis.spaceID, localOwner: fixture.owner, clock: Date.init
            ).read(spaceID: spaceID)
        }
        let encoder = NativeDataArchiveEncoder(), protection = CryptoKitNativeBackupProtection()
        return .init(
            services: .init(
                registry: registry, store: store,
                preparation: .init(files: NativeLocalBackupFileReader(), encoder: encoder, protection: protection),
                recovery: .init(
                    store: store, encoding: NativeLocalRestoreIntentCodec(), archives: encoder,
                    backup: protection, protection: CryptoKitRestoreIntentProtection()),
                source: source),
            now: Date.init, mayDisclose: { true }, onAccepted: onAccepted)
    }
}

actor ObservedRestorePreparationStore: NativeLocalRestoreRecoveryStore {
    var retention: SwiftDataLocalDataRegistry
    var abandonment: SwiftDataLocalDataRegistry
    private(set) var retentions = 0
    private var inspectionFails = false
    private(set) var original: NativeReviewedLocalRestore?
    private(set) var intent: NativeProtectedLocalRestore?
    init(retention: SwiftDataLocalDataRegistry, abandonment: SwiftDataLocalDataRegistry) {
        self.retention = retention; self.abandonment = abandonment
    }
    func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestorePreparationLookup {
        if inspectionFails { throw RestoreRestartFault.beforeSave }
        return try await abandonment.inspectRestorePreparation(original, expected: expected)
    }
    func failInspection() { inspectionFails = true }
    func setRetention(_ registry: SwiftDataLocalDataRegistry) { retention = registry }
    func setAbandonment(_ registry: SwiftDataLocalDataRegistry) { abandonment = registry }
    func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) async throws {
        retentions += 1; original = review; self.intent = intent
        try await retention.retain(intent, review: review)
    }
    func pendingRestores() async throws -> [NativeProtectedLocalRestore] { try await abandonment.pendingRestores() }
    func pendingRestore(operationID: UUID) async throws -> NativeProtectedLocalRestore? {
        try await abandonment.pendingRestore(operationID: operationID)
    }
    func executeRetained(
        _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        try await abandonment.executeRetained(review, intent: intent, at: instant)
    }
    func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestoreLookup? {
        try await abandonment.abandonRestore(original, expected: expected)
    }
    func restoreResults() async throws -> [NativeLocalRestoreLookup] { try await abandonment.restoreResults() }
}
