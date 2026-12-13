import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeRestorePreparationAbandonmentTests {
    @Test(arguments: ["retry", "discard"])
    func reconciledOriginalOpensItsReceiptDestinationAfterAnotherBookIsSelected(route: String) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let opened = RestoreAcceptedDestinationCallbacks()
        let session = try makeSession(fixture, registry: current, store: store) { opened.values.append($0) }
        let file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        #expect(session.hasOriginalPreparation && session.failed && session.accepted == nil)
        let original = try #require(await store.original), intent = try #require(await store.intent)
        let accepted = try await current.executeRetained(original, intent: intent, at: Date())
        let destination = try #require(accepted.receipt.destinations.first).book
        let restored = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: fixture.disk.root), spaceID: destination.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        let restoredBefore = try await restored.read(spaceID: destination.spaceID)
        let selectOriginal = try await current.prepareSelection(
            spaceID: fixture.source.basis.spaceID, source: restoredBefore.basis)
        let otherSelection = try await current.select(selectOriginal, at: Date())
        #expect(otherSelection.registry.selectedSpaceID == fixture.source.basis.spaceID)
        if route == "retry" {
            await session.prepare(
                atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Ignored name")
        } else {
            #expect(!(await session.discard()))
        }
        #expect(session.accepted?.receipt == accepted.receipt && !session.failed && !session.unknown)
        #expect(try await current.read() == otherSelection.registry)
        #expect(opened.values.isEmpty)
        await session.openAccepted()
        let afterOpen = try await current.read()
        #expect(!session.failed)
        #expect(afterOpen.selectedSpaceID == destination.spaceID)
        #expect(opened.values.count == 1)
        #expect(opened.values.first?.selectedSpaceID == destination.spaceID)
        #expect(opened.values.first == afterOpen)
        #expect(try await current.lookup(operationID: original.operationID) == .accepted(accepted.receipt))
        #expect(try await current.pendingRestores().isEmpty)
        #expect(await store.retentions == 1)
        let source = try SwiftDataLedgerRepository(
            storeURL: fixture.disk.root.appending(path: "ledger.sqlite"), spaceID: fixture.source.basis.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        #expect(try await source.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        #expect(try await restored.read(spaceID: destination.spaceID) == restoredBefore)
        #expect(try Data(contentsOf: file) == fixture.backup.bytes)
    }
}

@MainActor private final class RestoreAcceptedDestinationCallbacks {
    var values: [NativeLocalRegistryRead] = []
}
