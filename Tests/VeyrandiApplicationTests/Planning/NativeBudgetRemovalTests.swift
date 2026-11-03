import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetRemovalTests {
    @Test func removeArchivesAndUndoRestoresEnvelopesLimitsAndMoves() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan { [try fixture.move($0, from: fixture.groceries, to: fixture.eatingOut, "5")] }
        let read = try fixture.read(fixture.book([plan]))
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: plan.budget.id, read: read, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        #expect(removal.undo.kind == .removed)
        #expect(removal.undo.before == plan)
        let later = fixture.instant.addingTimeInterval(60)
        let removed = try fixture.applying(removal.prepared, to: read, at: later)
        let archived = try #require(removed.ledger.planning.budgets.first)
        #expect(archived.budget.metadata.state == .archived)
        #expect(throws: NativeBudgetRemoval.Refusal.missing) {
            try NativeBudgetRemoval.prepareRemove(
                budgetID: plan.budget.id, read: removed, deviceID: fixture.device, operationID: UUID(), at: later)
        }
        // The receipt from the trial and the receipt from the accepted read both pass the revision check.
        let receipt = try NativeBudgetUndo.receipt(
            kind: .removed, before: plan, budgetID: plan.budget.id, read: removed)
        for undo in [removal.undo, receipt] {
            let restore = try NativeBudgetRemoval.prepareUndo(
                undo, read: removed, deviceID: fixture.device, operationID: UUID(), at: later)
            let restored = try fixture.applying(restore, to: removed, at: later)
            let value = try #require(restored.ledger.planning.budgets.first)
            #expect(value.budget.metadata.state == .active)
            #expect(value.rules.map(\.limit) == plan.rules.map(\.limit))
            #expect(value.rules.map(\.id) == plan.rules.map(\.id))
            #expect(value.limitMoves.map(\.id) == plan.limitMoves.map(\.id))
            #expect(value.schedule == plan.schedule)
        }
    }

    @Test func undoRefusesAfterANewerChange() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: plan.budget.id, read: read, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let removed = try fixture.applying(removal.prepared, to: read, at: fixture.instant)
        let restore = try NativeBudgetRemoval.prepareUndo(
            removal.undo, read: removed, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let restored = try fixture.applying(restore, to: removed, at: fixture.instant)
        #expect(throws: NativeBudgetRemoval.Refusal.changed) {
            try NativeBudgetRemoval.prepareUndo(
                removal.undo, read: restored, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        }
        #expect(throws: NativeBudgetRemoval.Refusal.missing) {
            try NativeBudgetRemoval.prepareUndo(
                removal.undo, read: fixture.read(fixture.book([])), deviceID: fixture.device, operationID: UUID(),
                at: fixture.instant)
        }
    }

    @Test func removeFromAStaleEditorRefusesANewerStoredBudget() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let empty = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        let created = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: try fixture.eur("400")), read: empty, deviceID: fixture.device,
            at: fixture.instant)
        let first = try fixture.applying(created, to: empty, at: fixture.instant)
        let reviewed = try #require(first.ledger.planning.budgets.first)
        var edit = try NativeBudgetInput(editing: reviewed)
        edit.name = "Home"
        let newer = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: try fixture.eur("500")), read: first, deviceID: fixture.device,
            at: fixture.instant)
        let second = try fixture.applying(newer, to: first, at: fixture.instant)
        #expect(throws: NativeBudgetRemoval.Refusal.changed) {
            try NativeBudgetRemoval.prepareRemove(
                budgetID: reviewed.budget.id, original: reviewed, read: second, deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant)
        }
        let current = try #require(second.ledger.planning.budgets.first)
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: current.budget.id, original: current, read: second, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant)
        #expect(removal.undo.before == current)
    }

    @Test func undoOfASaveRestoresTheEarlierContentAndUndoOfACreationArchives() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let empty = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        let created = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: try fixture.eur("400")), read: empty, deviceID: fixture.device,
            at: fixture.instant)
        let first = try fixture.applying(created, to: empty, at: fixture.instant)
        let creation = try NativeBudgetUndo.afterSave(original: nil, budgetID: input.budgetID, read: first)
        #expect(creation.kind == .created)
        var edit = try NativeBudgetInput(editing: creation.after)
        edit.name = "Home"
        let saved = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: try fixture.eur("500")), read: first, deviceID: fixture.device,
            at: fixture.instant)
        let second = try fixture.applying(saved, to: first, at: fixture.instant)
        let change = try NativeBudgetUndo.afterSave(original: creation.after, budgetID: input.budgetID, read: second)
        #expect(change.kind == .saved)
        #expect(throws: NativeBudgetRemoval.Refusal.changed) {
            try NativeBudgetRemoval.prepareUndo(
                creation, read: second, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        }
        let undoSave = try NativeBudgetRemoval.prepareUndo(
            change, read: second, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let third = try fixture.applying(undoSave, to: second, at: fixture.instant)
        let restored = try #require(third.ledger.planning.budgets.first)
        #expect(restored.budget.definition.name == "Household")
        #expect(restored.schedule.limit == (try fixture.eur("400")))
        #expect(restored.budget.metadata.revision.rawValue == 2)
        let recreated = try NativeBudgetUndo.receipt(kind: .created, before: nil, budgetID: input.budgetID, read: third)
        let undoCreate = try NativeBudgetRemoval.prepareUndo(
            recreated, read: third, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let fourth = try fixture.applying(undoCreate, to: third, at: fixture.instant)
        #expect(fourth.ledger.planning.budgets.first?.budget.metadata.state == .archived)
    }

    @Test func cashBudgetRemovalArchivesItsTargetAndRefusesReservedCash() throws {
        let fixture = try NativeEntryFixture()
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var owner = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        owner.name = "Food"; owner.category = .named("Groceries"); owner.currency = .eur; owner.cycle = .weeks(1)
        let created = try NativeCashBudgetPreparation.prepare(
            owner, read: fixture.read(start), deviceID: fixture.device, at: fixture.instant)
        let book = try start.applying(created.command, at: fixture.instant).book
        let read = try fixture.read(book)
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: owner.budgetID, read: read, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        #expect(removal.undo.beforeTarget == created.source.target)
        let removed = try fixture.read(book.applying(removal.prepared.command, at: fixture.instant).book)
        #expect(removed.ledger.planning.targets.first?.metadata.state == .archived)
        #expect(removed.ledger.planning.budgets.first?.budget.metadata.state == .archived)
        let restore = try NativeBudgetRemoval.prepareUndo(
            removal.undo, read: removed, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let restored = try fixture.read(removed.ledger.applying(restore.command, at: fixture.instant).book)
        #expect(restored.ledger.planning.targets.first?.metadata.state == .active)
        #expect(restored.ledger.planning.budgets.first?.budget.metadata.state == .active)

        var assignment = NativeCashBudgetAssignmentInput(
            budget: created.source, period: created.source.plan.periods[0], cutoff: fixture.day,
            timeZoneIdentifier: "UTC")
        assignment.source = .pool
        let assigned = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: Money("100", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        let funded = try fixture.read(book.applying(assigned.command, at: fixture.instant).book)
        #expect(throws: NativeBudgetRemoval.Refusal.reservedCash) {
            try NativeBudgetRemoval.prepareRemove(
                budgetID: owner.budgetID, read: funded, deviceID: fixture.device, operationID: UUID(),
                at: fixture.instant)
        }
    }
}
