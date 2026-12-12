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
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await writer.commit(
            fixture.setup(), expectedBasis: try await writer.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let before = try await writer.read(spaceID: fixture.space).ledger
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init
        )
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        let reviewedBasis = try await writer.read(spaceID: fixture.space).basis
        await #expect(throws: (any Error).self) {
            try await failing.commit(
                command, expectedBasis: reviewedBasis,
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
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await writer.commit(
            fixture.setup(), expectedBasis: try await writer.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let before = try await writer.read(spaceID: fixture.space).ledger
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .beforeSave { throw InjectedLedgerFailure.beforeSave }
            }, clock: Date.init)
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        let reviewedBasis = try await writer.read(spaceID: fixture.space).basis
        await #expect(throws: InjectedLedgerFailure.self) {
            try await failing.commit(
                command, expectedBasis: reviewedBasis,
                at: fixture.instant)
        }
        #expect(try await failing.read(spaceID: fixture.space).ledger == before)
        _ = try await writer.commit(
            command, expectedBasis: reviewedBasis,
            at: fixture.instant)
        #expect(try await writer.read(spaceID: fixture.space).ledger.events.count == 1)
    }

    @Test("Lost acknowledgement is recovered from its durable original operation after reopening")
    func lostAcknowledgement() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await writer.commit(
            fixture.setup(), expectedBasis: try await writer.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw InjectedLedgerFailure.acknowledgement }
            }, clock: Date.init)
        let command = try fixture.command("transfer", [.event(fixture.transfer())])
        let reviewedBasis = try await writer.read(spaceID: fixture.space).basis
        await #expect(throws: InjectedLedgerFailure.self) {
            try await interrupted.commit(
                command, expectedBasis: reviewedBasis,
                at: fixture.instant)
        }
        let restarted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await restarted.commit(
            command, expectedBasis: reviewedBasis,
            at: fixture.instant.addingTimeInterval(1))
        #expect(result.application.replayed)
        #expect(result.application.book.events.count == 1)
        #expect(result.application.book.journal.count == 2)
        #expect(
            try result.application.book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("398", currency: .eur)))
    }

    @Test func correctionsSurviveRepeatedLostAcknowledgementsAndReopen() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw InjectedLedgerFailure.acknowledgement }
            }, clock: Date.init)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: folder.appending(path: "reviews.store"), spaceID: fixture.space)
        let commands = NativeBookCommands(
            repository: writer, reviews: reviews,
            executor: SwiftDataReviewedCommandExecutor(ledger: writer, reviews: reviews))
        func submit(_ command: LedgerCommand, from source: FinancialEngineRead) async throws -> FinancialEngineRead {
            let review = try await commands.prepare(
                command, expectedBasis: source.basis, source: source, at: fixture.instant)
            guard case .accepted(let accepted) = await commands.commit(review, at: fixture.instant),
                case .accepted(let replay) = await commands.commit(review, at: fixture.instant)
            else { throw DomainValidationError.conflict }
            #expect(replay == accepted)
            #expect(accepted.ledger.accepted(command))
            return accepted
        }
        let initial = try await writer.read(spaceID: fixture.space)
        var current = try await submit(fixture.setup(), from: initial)
        for (index, amount) in ["12.50", "10", "5"].enumerated() {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
            if index == 1 {
                draft = try .editing(#require(current.ledger.events.first), book: current.ledger)
            }
            draft.source = fixture.destinationOpening.accountUnit
            draft.amountText = amount
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: current,
                deviceID: fixture.device, instant: fixture.instant)
            current = try await submit(prepared.command, from: current)
        }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == current)
        #expect(read.ledger.events.count == 2)
        #expect(read.ledger.journal.count == 4)
        #expect(
            try read.ledger.balance(for: fixture.destinationOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("85", currency: .eur)))
    }

    @Test("Write denial and foreign read scopes never mutate the accepted book")
    func permissionsAndScope() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.store"), spaceID: fixture.space, localOwner: fixture.owner,
            allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await repository.commit(
                fixture.setup(),
                expectedBasis: try await repository.read(spaceID: fixture.space).basis,
                at: fixture.instant)
        }
        await #expect(throws: DomainValidationError.scopeMismatch) { try await repository.read(spaceID: SpaceID()) }
        #expect(try await repository.read(spaceID: fixture.space).ledger.accounts.isEmpty)
    }

    @Test("A read on a read-only repository never writes the store identity")
    func readOnlyReadLeavesIdentityUnwritten() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let denied = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        let deniedStore = try await denied.read(spaceID: fixture.space).basis.storeID
        let unsaved = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init
        )
        let unsavedStore = try await unsaved.read(spaceID: fixture.space).basis.storeID
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let accepted = try await writer.read(spaceID: fixture.space).basis.storeID
        #expect(accepted != deniedStore)
        #expect(accepted != unsavedStore)
        #expect(try await denied.read(spaceID: fixture.space).basis.storeID == accepted)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
