import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

private enum InjectedLedgerFailure: Error { case beforeSave, acknowledgement }

@Suite("Durable ledger failure and receipt recovery")
struct NativeLedgerRecoveryTests {
    @Test("Mutated command context rolls back when storage cannot accept the save")
    func realReadOnlyStorageFailure() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        _ = try await writer.commit(
            fixture.setup(), expectedGeneration: try await writer.read(spaceID: fixture.space).ledger.generation,
            at: fixture.instant)
        let before = try await writer.read(spaceID: fixture.space).ledger
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false)
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        await #expect(throws: (any Error).self) {
            try await failing.commit(
                command, expectedGeneration: try await failing.read(spaceID: fixture.space).ledger.generation,
                at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space).ledger == before)
        #expect(try await failing.read(spaceID: fixture.space).ledger == before)
    }

    @Test("Failure after mutation and before save keeps accepted ledger and journal unchanged")
    func pendingRollback() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        _ = try await writer.commit(
            fixture.setup(), expectedGeneration: try await writer.read(spaceID: fixture.space).ledger.generation,
            at: fixture.instant)
        let before = try await writer.read(spaceID: fixture.space).ledger
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .beforeSave { throw InjectedLedgerFailure.beforeSave }
            })
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        await #expect(throws: InjectedLedgerFailure.self) {
            try await failing.commit(
                command, expectedGeneration: try await failing.read(spaceID: fixture.space).ledger.generation,
                at: fixture.instant)
        }
        #expect(try await failing.read(spaceID: fixture.space).ledger == before)
        _ = try await writer.commit(
            command, expectedGeneration: try await writer.read(spaceID: fixture.space).ledger.generation,
            at: fixture.instant)
        #expect(try await writer.read(spaceID: fixture.space).ledger.events.count == 1)
    }

    @Test("Lost acknowledgement is recovered from its durable original operation after reopening")
    func lostAcknowledgement() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        _ = try await writer.commit(
            fixture.setup(), expectedGeneration: try await writer.read(spaceID: fixture.space).ledger.generation,
            at: fixture.instant)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw InjectedLedgerFailure.acknowledgement }
            })
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        await #expect(throws: InjectedLedgerFailure.self) {
            try await interrupted.commit(
                command, expectedGeneration: try await interrupted.read(spaceID: fixture.space).ledger.generation,
                at: fixture.instant)
        }
        let restarted = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let result = try await restarted.commit(
            command, expectedGeneration: try await restarted.read(spaceID: fixture.space).ledger.generation,
            at: fixture.instant.addingTimeInterval(1))
        #expect(result.application.replayed)
        #expect(result.application.book.events.count == 1)
        #expect(result.application.book.journal.count == 2)
        #expect(
            try result.application.book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("398", currency: .eur)))
    }

    @Test("Write denial and foreign read scopes never mutate the accepted book")
    func permissionsAndScope() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.store"), spaceID: fixture.space, localOwner: fixture.owner,
            allowsWrites: false)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await repository.commit(
                fixture.setup(),
                expectedGeneration: try await repository.read(spaceID: fixture.space).ledger.generation,
                at: fixture.instant)
        }
        await #expect(throws: DomainValidationError.scopeMismatch) { try await repository.read(spaceID: SpaceID()) }
        #expect(try await repository.read(spaceID: fixture.space).ledger.accounts.isEmpty)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
