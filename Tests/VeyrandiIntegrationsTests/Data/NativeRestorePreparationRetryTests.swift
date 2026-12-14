import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeRestorePreparationAbandonmentTests {
    @Test(arguments: ["wrong-code", "lookup-unavailable", "cancelled"])
    func blockedOriginalRetryNeverResealsOrDropsCandidate(reason: String) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store), file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        let original = try #require(await store.original), intent = try #require(await store.intent)
        await store.setRetention(current)
        if reason == "lookup-unavailable" { await store.failInspection() }
        if reason == "cancelled" {
            _ = try await current.abandonRestore(original, expected: original.registry.basis)
        }
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 0x87, count: 32))
        await session.prepare(
            atURL: file,
            recoveryText: reason == "wrong-code" ? code.displayText : fixture.backup.recoveryCode.displayText,
            name: "Replacement copy")
        #expect(session.hasOriginalPreparation && session.review == nil && session.failed)
        let observedReview = await store.original, observedIntent = await store.intent
        #expect(observedReview == original && observedIntent == intent)
        #expect(await store.retentions == 1)
        #expect(try await current.pendingRestores() == (reason == "cancelled" ? [] : [intent]))
        #expect(try await current.read() == original.registry)
    }

    @Test func prepareRetryReconcilesAcceptedReceiptWithoutResealing() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store), file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        let original = try #require(await store.original), intent = try #require(await store.intent)
        let accepted = try await current.executeRetained(original, intent: intent, at: Date())
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Changed copy")
        #expect(session.accepted == accepted && !session.failed && !session.unknown)
        #expect(!session.hasOriginalPreparation && session.intent == nil)
        #expect(await store.retentions == 1)
        #expect(try await current.read() == accepted.registry)
    }

    @Test func checkedPreparationLookupPreservesDeletedOriginalReceipt() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry(), intent = try await fixture.retain(registry)
        let restored = try await registry.executeRetained(fixture.review, intent: intent, at: Date())
        let book = try #require(restored.receipt.destinations.first).book
        let repository = try SwiftDataLedgerRepository(
            storeURL: book.ledgerURL(in: fixture.disk.root), spaceID: book.spaceID, localOwner: fixture.owner,
            clock: Date.init)
        let source = try await repository.read(spaceID: book.spaceID)
        let deletion = try await registry.prepareDeletion(
            source: source.basis, replacementSpaceID: fixture.source.basis.spaceID)
        let deleted = try await registry.delete(deletion, at: Date())
        let lookup = try #require(try await registry.lookup(operationID: fixture.review.operationID))
        guard case .deleted(let tombstone) = lookup else { Issue.record("Original receipt is not deleted"); return }
        #expect(
            try await registry.inspectRestorePreparation(
                fixture.review, expected: deleted.registry.basis) == .deleted(tombstone))
        #expect(try await registry.read() == deleted.registry)
    }
}
