import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable ledger version and typed-payload checks")
struct NativeLedgerConflictTests {
    @Test("A changed payload under the same operation is rejected after reopening")
    func changedPayload() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let command = try fixture.setup()
        let originalBasis = try await writer.read(spaceID: fixture.space).basis
        _ = try await writer.commit(
            command, expectedBasis: originalBasis,
            at: fixture.instant)
        let restarted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await restarted.read(spaceID: fixture.space).ledger
        let changed = try fixture.command("same", [.event(fixture.transfer())], identity: command.identity)
        #expect(before.accepted(command))
        #expect(!before.accepted(changed))
        #expect(before.receipt(for: command.identity.operationID) == before.journal.first)
        await #expect(throws: DomainValidationError.conflict) {
            try await restarted.commit(
                changed, expectedBasis: originalBasis,
                at: fixture.instant)
        }
        #expect(try await restarted.read(spaceID: fixture.space).ledger == before)
    }

    @Test("Stale correction and foreign financial commands preserve accepted balances")
    func staleAndForeign() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.store"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let opening = try AccountOpening(
            id: fixture.sourceOpening.id, metadata: fixture.sourceOpening.metadata,
            unit: fixture.sourceUnit, amount: Money("600", currency: .eur), date: fixture.day)
        let target = LedgerEntityReference.opening(.init(spaceID: fixture.space, id: opening.id))
        let correction = try fixture.command(
            "correct", [.opening(opening)],
            identity: CommandIdentity(
                payloadDigest: "correct", expectedRevisions: [.init(target: target, revision: .initial)]))
        _ = try await repository.commit(
            correction, expectedBasis: try await repository.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let before = try await repository.read(spaceID: fixture.space).ledger
        let stale = try fixture.command(
            "stale", [.opening(opening)],
            identity: CommandIdentity(
                payloadDigest: "stale", expectedRevisions: [.init(target: target, revision: .initial)]))
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(
                stale, expectedBasis: try await repository.read(spaceID: fixture.space).basis,
                at: fixture.instant)
        }
        let foreign = try NativeLedgerFixture()
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await repository.commit(
                foreign.setup(),
                expectedBasis: try await repository.read(spaceID: fixture.space).basis,
                at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space).ledger == before)
    }
}
