import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// Undo of a created, saved, or removed budget through the real ledger session, with a controlled store.
@MainActor
struct NativeBudgetUndoNoticeBehaviorTests {
    @Test("Undo of a created budget archives it and clears the notice")
    func undoCreated() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        #expect(notice.message == .created && notice.canUndo && !notice.canRetry && notice.canClose)
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == nil && notice.undo == nil && !notice.canUndo)
        #expect(notice.restoredCount == 1 && !notice.isUndoing)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == false)
    }

    @Test("Undo of an editor save restores the earlier budget")
    func undoSaved() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let original = try #require(fixture.plan(id))
        var edit = try NativeBudgetInput(editing: original)
        edit.name = "Household plus"
        try await fixture.save(edit, limit: "450", at: fixture.instant.addingTimeInterval(30))
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: original, budgetID: id, read: fixture.ledger.financialRead)
        #expect(notice.message == .saved && notice.canUndo)
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == nil && notice.restoredCount == 1)
        #expect(fixture.plan(id)?.budget.definition.name == "Household")
    }

    @Test("Undo of a removal makes the budget active again")
    func undoRemoved() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let read = try #require(fixture.ledger.financialRead)
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: id, read: read, deviceID: fixture.ledger.deviceID, operationID: UUID(),
            at: fixture.instant.addingTimeInterval(30))
        #expect(
            await fixture.ledger.commit(
                removal.prepared.command, expectedBasis: removal.prepared.expectedBasis,
                at: fixture.instant.addingTimeInterval(30)))
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == false)
        let notice = NativeBudgetUndoNotice()
        notice.post(removal.undo)
        #expect(notice.message == .removed && notice.canUndo)
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == nil && notice.restoredCount == 1)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("A newer change of the budget refuses the Undo and states Review changed")
    func newerChangeRefusesUndo() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        var edit = try NativeBudgetInput(editing: try #require(fixture.plan(id)))
        edit.name = "Household edited"
        try await fixture.save(edit, limit: "300", at: fixture.instant.addingTimeInterval(30))
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .reviewChanged && notice.undo == nil && !notice.canUndo)
        #expect(notice.restoredCount == 0)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("A receipt from another space refuses the Undo")
    func otherSpaceRefusesUndo() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let other = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        await notice.runUndo(ledger: other.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .reviewChanged && notice.undo == nil)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("Without a ledger read the Undo cannot save and stays available for a retry")
    func noReadKeepsRetry() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        let unloaded = try await UndoNoticeFixture.make(load: false, space: fixture.ledger.spaceID)
        await notice.runUndo(ledger: unloaded.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .couldNotSave && notice.undo != nil)
        #expect(notice.canRetry && !notice.canUndo && notice.canClose)
        notice.clear()
        #expect(notice.message == nil && notice.undo == nil && !notice.canRetry)
    }

    @Test("A rejected save states Could not save, and a retry sends the same command")
    func rejectedSaveRetries() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        await fixture.repository.rejectNextCommit()
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .couldNotSave && notice.canRetry && !notice.isUnresolved)
        let rejected = try #require(await fixture.repository.attempts.last)
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(90))
        #expect(notice.message == nil && notice.restoredCount == 1)
        #expect(await fixture.repository.attempts.last == rejected)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == false)
    }

    @Test("A notice that goes away takes back its failed Undo, so Unfinished changes cannot save it later")
    func clearedNoticeAbandonsFailedUndo() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        await fixture.repository.rejectNextCommit()
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .couldNotSave && fixture.ledger.pendingReviews.count == 1)
        notice.clear()
        #expect(notice.message == nil && notice.undo == nil)
        for _ in 0..<200 where !fixture.ledger.pendingReviews.isEmpty {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(fixture.ledger.pendingReviews.isEmpty)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("A write by another device between review and save checks again and then restores")
    func concurrentUnrelatedWriteRestores() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        let other = try fixture.creation("Travel", at: fixture.instant.addingTimeInterval(40))
        await fixture.repository.interpose(other.command, at: fixture.instant.addingTimeInterval(40))
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == nil && notice.restoredCount == 1)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == false)
        #expect(fixture.plan(other.plan.budget.id)?.budget.metadata.state.isActive == true)
        #expect(fixture.ledger.pendingReviews.isEmpty)
    }

    @Test("A write of the same budget between review and save states Review changed")
    func concurrentEditRefuses() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        var edit = try NativeBudgetInput(editing: try #require(fixture.plan(id)))
        edit.name = "Household elsewhere"
        let read = try #require(fixture.ledger.financialRead)
        let elsewhere = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: Money("75", currency: .eur)), read: read, deviceID: UUID(),
            at: fixture.instant.addingTimeInterval(40))
        await fixture.repository.interpose(elsewhere.command, at: fixture.instant.addingTimeInterval(40))
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .reviewChanged && notice.undo == nil && notice.restoredCount == 0)
        #expect(fixture.plan(id)?.budget.definition.name == "Household elsewhere")
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("A changed access during the Undo cannot abandon its review and states Could not save")
    func changedAccessStops() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        await fixture.repository.changeAccessOnNextCommit()
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .couldNotSave && notice.canRetry && notice.restoredCount == 0)
        #expect(fixture.ledger.failure == .conflict)
        #expect(fixture.ledger.pendingReviews.count == 1)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
    }

    @Test("Two conflicts in a row state Could not save, and a later retry restores")
    func repeatedConflictStops() async throws {
        let fixture = try await UndoNoticeFixture.make()
        let id = try await fixture.create("Household")
        let notice = NativeBudgetUndoNotice()
        notice.postSave(original: nil, budgetID: id, read: fixture.ledger.financialRead)
        let first = try fixture.creation("Travel", at: fixture.instant.addingTimeInterval(40))
        await fixture.repository.interpose(first.command, at: fixture.instant.addingTimeInterval(40))
        let read = try #require(fixture.ledger.financialRead)
        let afterFirst = try read.ledger.applying(first.command, at: fixture.instant.addingTimeInterval(40)).book
        let second = try fixture.creation("Garden", at: fixture.instant.addingTimeInterval(45), on: afterFirst)
        await fixture.repository.interpose(second.command, at: fixture.instant.addingTimeInterval(45))
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(60))
        #expect(notice.message == .couldNotSave && notice.canRetry)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == true)
        await notice.runUndo(ledger: fixture.ledger, at: fixture.instant.addingTimeInterval(90))
        #expect(notice.message == nil && notice.restoredCount == 1)
        #expect(fixture.plan(id)?.budget.metadata.state.isActive == false)
    }
}

@MainActor
private struct UndoNoticeFixture {
    let ledger: NativeLedgerSession
    let repository: UndoNoticeRepository
    let instant = Date(timeIntervalSince1970: 2_000)

    static func make(load: Bool = true, space: SpaceID = SpaceID()) async throws -> Self {
        let repository = try UndoNoticeRepository(space: space), reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()), reviewStore: reviews,
            planningDraftStore: NativeTestPlanningDraftStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID())
        if load { await ledger.load() }
        return .init(ledger: ledger, repository: repository)
    }

    func plan(_ id: EntityID<Budget>) -> BudgetPlan? {
        ledger.book?.planning.budgets.first { $0.budget.id == id }
    }

    /// A prepared new budget of 200 EUR against `book`, or against the current read.
    func creation(_ name: String, at time: Date, on book: LedgerBook? = nil) throws -> NativeBudgetPrepared {
        let current = try #require(ledger.financialRead)
        let read =
            try book.map { value in
                try FinancialEngineRead(
                    ledger: value,
                    basis: .init(
                        spaceID: current.basis.spaceID, principal: current.basis.principal,
                        storeID: current.basis.storeID, storeGeneration: value.generation,
                        accessRevision: current.basis.accessRevision))
            } ?? current
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        var input = NativeBudgetInput(spaceID: ledger.spaceID, anchor: day, horizonEnd: day)
        input.name = name; input.currency = .eur
        return try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("200", currency: .eur)), read: read, deviceID: UUID(), at: time)
    }

    /// Creates and saves a budget through the ledger session, and returns its identity.
    func create(_ name: String) async throws -> EntityID<Budget> {
        let prepared = try creation(name, at: instant)
        #expect(await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant))
        return prepared.plan.budget.id
    }

    func save(_ input: NativeBudgetInput, limit: String, at time: Date) async throws {
        let read = try #require(ledger.financialRead)
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money(limit, currency: .eur)), read: read, deviceID: ledger.deviceID, at: time)
        #expect(await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: time))
    }
}

/// A ledger store that can let another writer commit first, reject one save, or lose one acknowledgement.
private actor UndoNoticeRepository: LedgerRepository {
    private var book: LedgerBook
    private let owner = EntityID<LocalIdentity>(), storeID = UUID()
    private var interposed: [(LedgerCommand, Date)] = []
    private var rejectNext = false
    private var loseAcknowledgement = false
    private var unreadable = false
    private var access = Revision.initial
    private var changeAccess = false
    private(set) var attempts: [LedgerCommand] = []
    init(space: SpaceID) throws { book = try LedgerBook(spaceID: space) }
    func interpose(_ command: LedgerCommand, at instant: Date) { interposed.append((command, instant)) }
    func rejectNextCommit() { rejectNext = true }
    func loseNextAcknowledgement() { loseAcknowledgement = true }
    func restoreReads() { unreadable = false }
    /// The next commit finds a changed access revision, as after a change of sharing on another device.
    func changeAccessOnNextCommit() { changeAccess = true }
    func read(spaceID: SpaceID) throws -> FinancialEngineRead {
        guard !unreadable else { throw DomainValidationError.invalidState("controlled unreadable store") }
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        return try current()
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        attempts.append(command)
        if !interposed.isEmpty {
            let (other, time) = interposed.removeFirst()
            book = try book.applying(other, at: time).book
        }
        if changeAccess {
            changeAccess = false
            access = try access.advanced()
        }
        guard expectedBasis == (try current()).basis else { throw DomainValidationError.conflict }
        if rejectNext {
            rejectNext = false
            throw DomainValidationError.invalidState("controlled rejected save")
        }
        let result = try book.applying(command, at: instant)
        book = result.book
        if loseAcknowledgement {
            loseAcknowledgement = false
            unreadable = true
            throw DomainValidationError.invalidState("controlled lost acknowledgement")
        }
        return try .init(application: result, read: current())
    }
    private func current() throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: access)))
    }
}
