import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

private enum BudgetSaveInterruption: Error { case acknowledgement }

@Suite("Budget atomic recovery and authority")
struct NativeBudgetRecoveryTests {
    @Test("A real storage save failure retains the complete accepted financial read")
    func storageFailure() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await writer.read(spaceID: fixture.space)
        let readonlyStorage = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space,
            localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init)
        let command = try fixture.command("budget", [.budget(plan(fixture))], detailed: true)
        await #expect(throws: (any Error).self) {
            try await readonlyStorage.commit(command, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == before)
        #expect(try await readonlyStorage.read(spaceID: fixture.space) == before)
    }

    @Test("The saved original budget receipt is recovered after lost acknowledgement without duplicate periods")
    func lostAcknowledgement() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await writer.read(spaceID: fixture.space)
        let budget = try plan(fixture)
        let command = try fixture.command("budget", [.budget(budget)], detailed: true)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space,
            localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw BudgetSaveInterruption.acknowledgement }
            }, clock: Date.init)
        await #expect(throws: BudgetSaveInterruption.self) {
            try await interrupted.commit(command, expectedBasis: before.basis, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let receipt = try await reopened.commit(
            command, expectedBasis: before.basis,
            at: fixture.instant.addingTimeInterval(1))
        #expect(receipt.application.replayed)
        #expect(receipt.read.ledger.planning.budgets == [budget])
        #expect(receipt.read.ledger.journal.count == 1)
        #expect(receipt.read.ledger.revisions.count == 1)
        #expect(receipt.read.ledger.events.isEmpty)
        let changed = try fixture.command("changed", [.budget(plan(fixture))], identity: command.identity)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(changed, expectedBasis: receipt.read.basis, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == receipt.read)
    }

    @Test("Stale store or budget revisions and foreign owner scope cannot replace an accepted plan")
    func staleAndForeign() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let writer = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.store"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let budget = try plan(fixture)
        let command = try fixture.command("budget", [.budget(budget)])
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let saved = try await writer.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        let stale = try fixture.command("stale", [.budget(budget)])
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(stale, expectedBasis: initialBasis, at: fixture.instant)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(stale, expectedBasis: saved.read.basis, at: fixture.instant)
        }
        let foreign = try NativeLedgerFixture()
        let wrongSpace = try foreign.command("foreign", [.budget(plan(foreign))])
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await writer.commit(wrongSpace, expectedBasis: saved.read.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == saved.read)
    }

    private func plan(_ fixture: NativeLedgerFixture) throws -> BudgetPlan {
        let budget = try Budget(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Fortnight", mode: .expenseLimit, currency: .eur))
        let schedule = try BudgetSchedule(
            anchor: fixture.day, cycle: .weeks(2),
            horizon: .init(start: fixture.day, end: fixture.day.adding(days: 27)),
            limit: Money("150", currency: .eur), rollover: .init(mode: .signed))
        return try BudgetPlan.make(budget: budget, schedule: schedule)
    }

    private func directory() throws -> URL {
        let result = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: result, withIntermediateDirectories: true)
        return result
    }
}
