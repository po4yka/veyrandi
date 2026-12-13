import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeRestorePreparationAbandonmentTests {
    @Test(arguments: [false, true])
    func openingSelectionRetryKeepsOriginalOperationAfterRealWriteFailure(lostAck: Bool) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let fault = try fixture.registry(observer: { stage in
            if stage == (lostAck ? .afterSaveBeforeAcknowledgement : .beforeSave) {
                throw RestoreRestartFault.lostAcknowledgement
            }
        })
        let registry = ObservedRestoreOpeningRegistry(current: current, firstSelection: fault)
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let opened = RestoreOpeningSelectionCallbacks()
        let session = try makeSession(fixture, registry: registry, store: store) { opened.values.append($0) }
        let file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        let original = try #require(await store.original), intent = try #require(await store.intent)
        let accepted = try await current.executeRetained(original, intent: intent, at: Date())
        let destination = try #require(accepted.receipt.destinations.first).book
        let repository = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: fixture.disk.root), spaceID: destination.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        let before = try await repository.read(spaceID: destination.spaceID)
        let selection = try await current.prepareSelection(spaceID: fixture.source.basis.spaceID, source: before.basis)
        let other = try await current.select(selection, at: Date())
        let advancedRevision = try other.registry.basis.revision.advanced()
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Ignored copy")
        await session.openAccepted()
        #expect(session.failed && opened.values.isEmpty)
        let first = try #require(await registry.selections.first)
        let afterFailure = try await current.read()
        #expect(
            afterFailure.basis.revision
                == (lostAck ? advancedRevision : other.registry.basis.revision))
        await session.openAccepted()
        let attempts = await registry.selections
        #expect(attempts == [first, first])
        let afterRetry = try await current.read()
        #expect(afterRetry.basis.revision == advancedRevision)
        #expect(afterRetry.selectedSpaceID == destination.spaceID)
        #expect(!session.failed && opened.values == [afterRetry])
        #expect(session.accepted?.receipt == accepted.receipt)
        #expect(try await current.lookup(operationID: original.operationID) == .accepted(accepted.receipt))
        #expect(try await current.selectionReceipt(operationID: first.operationID) != nil)
        #expect(try await repository.read(spaceID: destination.spaceID) == before)
        let source = try SwiftDataLedgerRepository(
            storeURL: fixture.disk.root.appending(path: "ledger.sqlite"), spaceID: fixture.source.basis.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        #expect(try await source.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        #expect(await store.retentions == 1)
    }
}

@MainActor private final class RestoreOpeningSelectionCallbacks {
    var values: [NativeLocalRegistryRead] = []
}
