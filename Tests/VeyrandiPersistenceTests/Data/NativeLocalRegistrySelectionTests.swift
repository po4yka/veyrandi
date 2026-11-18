import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Checked native local book selection")
struct NativeLocalRegistrySelectionTests {
    @Test("Reviewed selection mounts the original real book and survives registry reopen without changing money")
    func selectReopensOriginalBookWithoutFinancialDispatch() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let restored = try await registry.restore(fixture.review, at: Date())
        let active = try await restoredRead(restored.receipt, fixture: fixture)
        let review = try await registry.prepareSelection(spaceID: fixture.source.basis.spaceID, source: active.basis)
        #expect(review.registry == restored.registry)
        #expect(review.target == fixture.source.basis)
        let accepted = try await registry.select(review, at: Date())
        #expect(accepted.registry.selectedSpaceID == fixture.source.basis.spaceID)
        let reopened = try fixture.registry()
        #expect(try await reopened.read() == accepted.registry)
        #expect(try await reopened.selectionReceipt(operationID: review.operationID) == accepted.receipt)
        #expect(try await reopened.select(review, at: Date()) == accepted)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let descriptor = try #require(fixture.review.destinations.first?.book)
        let copied = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: fixture.disk.directory), spaceID: descriptor.spaceID,
            localOwner: fixture.owner)
        #expect(try await copied.read(spaceID: descriptor.spaceID) == active)
    }

    @Test("A changed destination invalidates selection before the registry changes")
    func changedTargetDoesNotSwitchBook() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let restored = try await registry.restore(fixture.review, at: Date())
        let active = try await restoredRead(restored.receipt, fixture: fixture)
        let review = try await registry.prepareSelection(spaceID: fixture.source.basis.spaceID, source: active.basis)
        let account = try Account(
            metadata: .init(spaceID: fixture.source.basis.spaceID, createdAt: Date()),
            name: "Later destination account", type: .cash)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic destination change"), operations: [.account(account)],
            authorDeviceID: UUID())
        let current = try await fixture.disk.repository.commit(command, expectedBasis: fixture.source.basis, at: Date())
        await #expect(throws: DomainValidationError.conflict) { try await registry.select(review, at: Date()) }
        #expect(try await registry.read() == restored.registry)
        #expect(try await registry.selectionReceipt(operationID: review.operationID) == nil)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == current.read)
    }

    @Test("Selection save failure and lost acknowledgement retain exact original outcome without financial writes")
    func selectionRecoveryKeepsOriginalIdentity() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let restored = try await fixture.registry().restore(fixture.review, at: Date())
        let active = try await restoredRead(restored.receipt, fixture: fixture)
        let review = try await fixture.registry().prepareSelection(
            spaceID: fixture.source.basis.spaceID, source: active.basis)
        let failed = try fixture.registry { stage in
            if stage == .beforeSave { throw SelectionRecoveryFault.beforeSave }
        }
        await #expect(throws: SelectionRecoveryFault.beforeSave) { try await failed.select(review, at: Date()) }
        #expect(try await fixture.registry().read() == restored.registry)
        #expect(try await fixture.registry().selectionReceipt(operationID: review.operationID) == nil)
        let unknown = try fixture.registry { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw SelectionRecoveryFault.lostAcknowledgement }
        }
        await #expect(throws: SelectionRecoveryFault.lostAcknowledgement) {
            try await unknown.select(review, at: Date())
        }
        let original = try #require(try await fixture.registry().selectionReceipt(operationID: review.operationID))
        let retry = try await fixture.registry().select(review, at: Date())
        #expect(retry.receipt == original)
        #expect(original.canonicalDigest.count == 32)
        #expect(retry.registry.selectedSpaceID == fixture.source.basis.spaceID)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let changed = try NativeReviewedLocalBookSelection(
            operationID: review.operationID, registry: review.registry, source: review.source, target: review.source)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.registry().select(changed, at: Date())
        }
    }
    @Test("A replay of an accepted selection returns its receipt after a sync rebuild of the selected book")
    func replayAfterRebuildReturnsTheAcceptedReceipt() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        let otherFolder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: otherFolder, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: fixture.disk.directory)
            try? FileManager.default.removeItem(at: otherFolder)
        }
        let registry = try fixture.registry(), space = fixture.source.basis.spaceID
        let restored = try await registry.restore(fixture.review, at: Date())
        let active = try await restoredRead(restored.receipt, fixture: fixture)
        let review = try await registry.prepareSelection(spaceID: space, source: active.basis)
        let accepted = try await registry.select(review, at: Date())

        // Another device saved an earlier command, so the selected book rebuilds and raises its access generation.
        let earlierInstant = Date(timeIntervalSince1970: 1_000_000)
        let other = try SwiftDataLedgerRepository(
            storeURL: otherFolder.appending(path: "ledger.sqlite"), spaceID: space, localOwner: fixture.owner)
        let earlier = try Account(
            metadata: RecordMetadata(spaceID: space, createdAt: earlierInstant), name: "Earlier", type: .cash)
        _ = try await other.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "earlier"), operations: [.account(earlier)], authorDeviceID: UUID()),
            expectedBasis: other.read(spaceID: space).basis, at: earlierInstant)
        let merge = try await fixture.disk.repository.merge(
            other.syncCommands(spaceID: space).map(\.command), held: [], spaceID: space)
        #expect(merge.replayed)

        #expect(try await registry.select(review, at: Date()) == accepted)
    }
    @Test("The registry keeps the newest selection receipts only")
    func oldSelectionReceiptsLeaveTheRegistry() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let restored = try await registry.restore(fixture.review, at: Date())
        var active = try await restoredRead(restored.receipt, fixture: fixture).basis
        var other = fixture.source.basis
        var operations: [UUID] = []
        for _ in 0..<34 {
            let review = try await registry.prepareSelection(spaceID: other.spaceID, source: active)
            _ = try await registry.select(review, at: Date())
            operations.append(review.operationID)
            swap(&active, &other)
        }
        var kept = 0
        for operation in operations where try await registry.selectionReceipt(operationID: operation) != nil {
            kept += 1
        }
        #expect(kept == 32)
        #expect(try await registry.selectionReceipt(operationID: operations[0]) == nil)
        #expect(try await registry.selectionReceipt(operationID: operations[33]) != nil)
        #expect(try await fixture.registry().read().selectedSpaceID == active.spaceID)
    }

    private func restoredRead(
        _ receipt: NativeLocalRestoreReceipt, fixture: RegistryRecoveryFixture
    ) async throws -> FinancialEngineRead {
        let descriptor = try #require(receipt.destinations.first?.book)
        let repository = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: fixture.disk.directory), spaceID: descriptor.spaceID,
            localOwner: fixture.owner)
        return try await repository.read(spaceID: descriptor.spaceID)
    }

}

private enum SelectionRecoveryFault: Error { case beforeSave, lostAcknowledgement }
