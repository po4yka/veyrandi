import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeDebtOwnerRecoveryTests {
    @Test func failureBeforeSaveKeepsTheAcceptedBookAndOriginalDebtCommandRetryable() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let command = try ownerCommand(fixture)
        let failed = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: {
                if $0 == .beforeSave { throw DomainValidationError.invalidState("synthetic pre-save failure") }
            }, clock: Date.init)
        await #expect(throws: DomainValidationError.invalidState("synthetic pre-save failure")) {
            try await failed.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let readOnly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await readOnly.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let retry = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(retry.read.ledger.capital.debts.count == 1)
        #expect(retry.read.ledger.events == source.ledger.events)
    }

    @Test func lostAcknowledgementResolvesTheOriginalOwnerReceiptAndRejectsChangedPayload() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let command = try ownerCommand(fixture)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw DomainValidationError.conflict } },
            clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await interrupted.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        let restored = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await restored.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(result.application.replayed)
        #expect(result.read.ledger.capital.debts.count == 1)
        #expect(result.read.ledger.journal.count == 2)
        let changed = try LedgerCommand(
            identity: command.identity, operations: [.debt(changedPlan(result.read.ledger.capital.debts[0]))],
            authorDeviceID: command.authorDeviceID)
        await #expect(throws: DomainValidationError.conflict) {
            try await restored.commit(changed, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await restored.read(spaceID: fixture.space) == result.read)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
    private func ownerCommand(_ fixture: NativeLedgerFixture) throws -> LedgerCommand {
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Original loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        return try fixture.command("synthetic original debt", [.debt(plan)])
    }
    private func changedPlan(_ original: DebtPlan) throws -> DebtPlan {
        let debt = try Debt(
            id: original.debt.id, metadata: original.debt.metadata,
            definition: .init(name: "Changed loan", direction: .owed, principal: Money("110", currency: .eur)))
        return try .init(debt: debt, opened: original.opened, policy: original.policy)
    }
}
