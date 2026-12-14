import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeStaleReviewAbandonTests {
    @Test("A retained review that a sync rebuild made stale can still be discarded")
    func rebuildLeavesRetainedReviewDiscardable() async throws {
        let fixture = try await ReviewedExecutorFixture()
        let otherFolder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: otherFolder, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: fixture.folder)
            try? FileManager.default.removeItem(at: otherFolder)
        }
        let base = fixture.base, space = base.space
        let ledger = try SwiftDataLedgerRepository(
            storeURL: fixture.ledgerURL, spaceID: space, localOwner: base.owner, clock: Date.init)
        let local = try await ledger.commit(
            base.command("local", [.account(base.destination)]), expectedBasis: fixture.source.basis, at: base.instant)
        let unit = try await ledger.commit(
            base.command("local unit", [.unit(base.destinationUnit)]), expectedBasis: local.read.basis,
            at: base.instant)
        let review = try NativeReviewedLedgerCommand(
            command: base.command("stale", [.account(base.source)]), source: unit.read, preparedAt: base.instant)
        try await fixture.reviews.retain(review)

        let earlierInstant = base.instant.addingTimeInterval(-100)
        let other = try SwiftDataLedgerRepository(
            storeURL: otherFolder.appending(path: "ledger.sqlite"), spaceID: space, localOwner: base.owner,
            clock: Date.init)
        let earlier = try Account(
            metadata: RecordMetadata(spaceID: space, createdAt: earlierInstant), name: "Earlier", type: .cash)
        _ = try await other.commit(
            base.command("earlier", [.account(earlier)]),
            expectedBasis: other.read(spaceID: space).basis, at: earlierInstant)
        let incoming = try await other.syncCommands(spaceID: space).map(\.command)
        let merge = try await ledger.merge(incoming, held: [], spaceID: space)
        #expect(merge.replayed)
        #expect(merge.rejected.isEmpty)
        let rebuilt = try await ledger.read(spaceID: space)
        #expect(rebuilt.basis.accessRevision != review.basis.accessRevision)

        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.execute(review, at: base.instant)
        }
        let outcome = try await fixture.executor.abandon(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis, at: base.instant)
        #expect(outcome.disposition == .discarded)
        #expect(outcome.read == rebuilt)
        #expect(try await fixture.reviews.read(spaceID: space).isEmpty)
        #expect(try await fixture.executor.cancelledCommands(spaceID: space).map(\.operationID) == [review.operationID])
        let current = try NativeReviewedLedgerCommand(
            command: base.command("current", [.account(base.source)]), source: rebuilt, preparedAt: base.instant)
        try await fixture.reviews.retain(current)
        let later = try CalculationReadBasis(
            spaceID: space, principal: rebuilt.basis.principal, storeID: rebuilt.basis.storeID,
            storeGeneration: rebuilt.basis.storeGeneration,
            accessRevision: .init(spaceID: space, generation: rebuilt.basis.accessRevision.generation.advanced()))
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.abandon(
                operationID: current.operationID, payloadDigest: current.command.identity.payloadDigest,
                expectedBasis: later, at: base.instant)
        }
        #expect(try await fixture.reviews.read(spaceID: space) == [current])
    }

    @Test("A foreign review is discardable even with a matching local receipt", arguments: [false, true])
    func reviewOfAnotherStoreIsDiscardable(localReceipt: Bool) async throws {
        let fixture = try await ReviewedExecutorFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let base = fixture.base, space = base.space
        let own = try NativeReviewedLedgerCommand(
            command: base.command("foreign", [.account(base.source)]), source: fixture.source, preparedAt: base.instant)
        let basis = try CalculationReadBasis(
            spaceID: space, principal: fixture.source.basis.principal, storeID: UUID(),
            storeGeneration: fixture.source.basis.storeGeneration, accessRevision: fixture.source.basis.accessRevision)
        let foreign = try NativeReviewedLedgerCommand(
            command: own.command, basis: basis, units: own.units, preparedAt: base.instant)
        if localReceipt {
            try await fixture.reviews.retain(own)
            _ = try await fixture.executor.execute(own, at: base.instant)
        }
        try await fixture.reviews.retain(foreign)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.executor.execute(foreign, at: base.instant)
        }
        let outcome = try await fixture.executor.abandon(
            operationID: foreign.operationID, payloadDigest: foreign.command.identity.payloadDigest,
            expectedBasis: foreign.basis, at: base.instant)
        #expect(outcome.disposition == .discarded)
        #expect(outcome.read.ledger.accepted(own.command) == localReceipt)
        #expect(try await fixture.reviews.read(spaceID: space).isEmpty)
        #expect(try await fixture.executor.cancelledCommands(spaceID: space).isEmpty)
    }
}
