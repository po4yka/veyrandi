import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryRecordActionsTests {
    private func saved(
        _ fixture: NativeEntryFixture, _ kind: NativeEntryKind = .expense, amount: String = "20"
    ) throws -> (book: LedgerBook, event: LedgerEvent) {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: kind)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.note = "Boots"
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money(amount, currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        return (accepted, try #require(accepted.events.first))
    }

    @Test func refundReturnsMoneyToTheAccountAndStaysOutOfTheForm() throws {
        let fixture = try NativeEntryFixture()
        let (book, event) = try saved(fixture, .refund)
        #expect(event.components.first?.purpose == .refund)
        #expect(event.movements.first?.amount == (try Money("20", currency: .eur)))
        let balance = try book.balance(
            for: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), asOf: fixture.day)
        #expect(try balance.basis == .anchored(Money("520", currency: .eur)))
        #expect(!event.isEditableInEntryForm)
        #expect(throws: (any Error).self) { try NativeEntryDraft.editing(event, book: book) }
    }

    @Test func draftBecomesATemplateWithNoFinancialEffect() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .income)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.note = "Salary"
        let seed = try #require(
            try NativeTemplateSeed.template(
                from: draft, amount: Money("20", currency: .eur), in: book, at: fixture.instant))
        #expect(seed.candidate.purpose == .income)
        #expect(seed.currency == .eur)
        #expect(seed.candidate.amount == (try Money("20", currency: .eur)))
        #expect(seed.candidate.accountUnit == draft.source)
        #expect(seed.details.note == "Salary")
    }

    @Test func recordBecomesATemplateOnlyWhenItIsAnExpenseOrIncome() throws {
        let fixture = try NativeEntryFixture()
        let (book, expense) = try saved(fixture)
        let seed = try #require(try NativeTemplateSeed.template(from: expense, in: book, at: fixture.instant))
        #expect(seed.candidate.purpose == .expense)
        #expect(seed.candidate.amount == (try Money("20", currency: .eur)))
        #expect(seed.details.note == "Boots")
        let refund = try saved(fixture, .refund)
        #expect(try NativeTemplateSeed.template(from: refund.event, in: refund.book, at: fixture.instant) == nil)
    }

    @Test func foreignDraftBecomesAStorableTemplateWithoutAnAccount() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let usd = try Currency(code: "USD")
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft = try draft.selectingCurrency(usd, in: book)
        let seed = try #require(
            try NativeTemplateSeed.template(
                from: draft, amount: Money("5", currency: usd), in: book, at: fixture.instant))
        #expect(seed.currency == usd && seed.candidate.accountUnit == nil)
        let accepted = try book.applying(fixture.command("template", [.template(seed)]), at: fixture.instant).book
        #expect(accepted.catalog.templates.first?.candidate.amount == (try Money("5", currency: usd)))
    }

    @Test func trashUndoFindsTheGroupAndRestoresTheRecords() throws {
        let fixture = try NativeEntryFixture()
        let (book, event) = try saved(fixture)
        let reference = ScopedReference<LedgerEvent>(spaceID: fixture.space, id: event.id)
        let trash = try NativeRecordActions.trash(
            [reference], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let trashed = try book.applying(trash, at: fixture.instant).book
        let group = try #require(NativeRecordUndo.trashGroup(of: [event.id], in: trashed))
        let restore = try NativeRecordActions.restore(
            group, book: trashed, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let restored = try trashed.applying(restore, at: fixture.instant).book
        #expect(restored.events.first { $0.id == event.id }?.metadata.state.isActive == true)
        #expect(NativeRecordUndo.trashGroup(of: [event.id], in: restored) == nil)
    }

    @Test func oneNewerEditBlocksTheWholeUndo() throws {
        let fixture = try NativeEntryFixture()
        let (book, first) = try saved(fixture)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("3", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let before = try book.applying(prepared.command, at: fixture.instant).book
        let second = try #require(before.event(id: draft.eventID))
        var current = before
        for event in [first, second] {
            let component = try #require(event.components.first)
            var input = NativeRecordMetadataInput(
                original: event, component: .init(spaceID: fixture.space, id: component.id))
            input.note = "Changed"
            let command = try NativeRecordMetadataPreparation.prepare(
                input, book: current, deviceID: fixture.device, at: fixture.instant)
            current = try current.applying(command, at: fixture.instant).book
        }
        let revised = try #require(current.event(id: first.id))
        let other = try #require(current.event(id: second.id))
        let changes = [(edited: revised, prior: first), (edited: other, prior: second)]
        let undo = try NativeRecordActions.revertEdits(
            changes, book: current, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let restored = try current.applying(undo, at: fixture.instant).book
        for change in changes {
            let individual = try NativeRecordActions.revert(
                change, book: current, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
            let expected = try current.applying(individual, at: fixture.instant).book
            let result = try #require(restored.event(id: change.prior.id))
            #expect(result == expected.event(id: change.prior.id))
            #expect(result.content.annotations == change.prior.content.annotations)
            #expect(result.metadata.revision > change.edited.metadata.revision)
        }
        let partial = try NativeRecordActions.revert(
            changes[0], book: current, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let newer = try current.applying(partial, at: fixture.instant).book
        #expect(throws: DomainValidationError.conflict) {
            try NativeRecordActions.revertEdits(
                changes, book: newer, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        }
        #expect(newer.event(id: second.id) == other)
    }

    @Test func editUndoRestoresThePriorContentAndRefusesAnyNewerChange() throws {
        let fixture = try NativeEntryFixture()
        let (book, event) = try saved(fixture)
        let component = try #require(event.components.first)
        var input = NativeRecordMetadataInput(
            original: event, component: .init(spaceID: fixture.space, id: component.id))
        input.note = "Changed"
        input.excludedFromReports = true
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: fixture.instant)
        let edited = try book.applying(command, at: fixture.instant).book
        let after = try #require(edited.events.first { $0.id == event.id })
        #expect(after.content.note == "Changed")
        let undo = try NativeRecordActions.revert(
            (edited: after, prior: event), book: edited, deviceID: fixture.device, operationID: UUID(),
            at: fixture.instant)
        let reverted = try edited.applying(undo, at: fixture.instant).book
        let current = try #require(reverted.events.first { $0.id == event.id })
        #expect(current.content.note == "Boots")
        #expect(!current.content.annotations.excludedFromReports)
        #expect(throws: DomainValidationError.conflict) {
            try NativeRecordActions.revert(
                (edited: after, prior: event), book: reverted, deviceID: fixture.device, operationID: UUID(),
                at: fixture.instant)
        }
    }
}
