import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A repeat draft copies a record. The record can change before the person saves the copy.
struct NativeEntryRepeatSourceTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let existing: LedgerEvent

    init() throws {
        fixture = try NativeEntryFixture()
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: fixture.read(start),
            deviceID: fixture.device, instant: fixture.instant)
        book = try start.applying(prepared.command, at: fixture.instant).book
        existing = try #require(book.events.first { $0.id == draft.eventID })
    }

    private func save(_ draft: NativeEntryDraft, in book: LedgerBook) throws -> LedgerBook {
        let later = fixture.instant.addingTimeInterval(120)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: later)
        return try book.applying(prepared.command, at: later).book
    }

    @Test("A repeat draft saves after its source record moved to Trash")
    func sourceInTrash() throws {
        let operation = try NativeEntryRecentOperation(event: existing, book: book)
        let draft = try NativeEntryDraft.repeating(
            operation, book: book, date: fixture.day, inputLocaleIdentifier: "en_US")
        let trash = try NativeRecordActions.trash(
            [.init(spaceID: book.spaceID, id: existing.id)], book: book, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(60))
        let trashed = try book.applying(trash, at: fixture.instant.addingTimeInterval(60)).book
        let saved = try save(draft, in: trashed)
        #expect(saved.events.contains { $0.id == draft.eventID && $0.metadata.state.isActive })
    }

    @Test("A repeat draft saves after its source record changed")
    func sourceEdited() throws {
        let operation = try NativeEntryRecentOperation(event: existing, book: book)
        let draft = try NativeEntryDraft.repeating(
            operation, book: book, date: fixture.day, inputLocaleIdentifier: "en_US")
        var edit = try NativeEntryDraft.editing(existing, book: book)
        edit.note = "Changed"
        let edited = try save(edit, in: book)
        #expect(edited.events.first { $0.id == existing.id } != existing)
        let saved = try save(draft, in: edited)
        #expect(saved.events.contains { $0.id == draft.eventID })
    }

    @Test("Only a transfer has a received amount")
    func receivedAmount() throws {
        var income = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .income)
        income.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let withIncome = try save(income, in: book)
        let event = try #require(withIncome.events.first { $0.id == income.eventID })
        #expect(try NativeEntryRecentOperation(event: event, book: withIncome).received == nil)
        #expect(try NativeEntryRecentOperation(event: existing, book: book).received == nil)
        let transfer = try fixture.transfer()
        let withTransfer = try book.applying(fixture.command("transfer", [.event(transfer)]), at: fixture.instant).book
        #expect(
            try NativeEntryRecentOperation(event: transfer, book: withTransfer).received
                == (try Money("100", currency: .eur)))
    }

    @Test("The duplicate hint reads an amount that is still a sum")
    func arithmeticAmount() throws {
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, inputLocaleIdentifier: "en_US")
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.amountText = "12+0.50"
        #expect(NativeEntryDuplicate.match(draft, book: book, arithmetic: true)?.id == existing.id)
        #expect(NativeEntryDuplicate.match(draft, book: book) == nil, "Without arithmetic a sum is not an amount")
        draft.amountText = "12.50"
        #expect(NativeEntryDuplicate.match(draft, book: book, arithmetic: true)?.id == existing.id)
    }
}
