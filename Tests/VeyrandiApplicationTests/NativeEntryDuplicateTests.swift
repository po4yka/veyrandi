import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryDuplicateTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let existing: LedgerEvent

    init() throws {
        fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("12.50", currency: .eur))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id), unit: fixture.sourceUnit,
            amount: Money("-12.50", currency: .eur))
        existing = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [move]))
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            .applying(fixture.command("expense", [.event(existing)]), at: fixture.instant).book
    }

    private func draft(_ amount: String, day: FinancialDate? = nil) -> NativeEntryDraft {
        var value = NativeEntryDraft(spaceID: fixture.space, date: day ?? fixture.day, inputLocaleIdentifier: "en_US")
        value.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        value.amountText = amount
        return value
    }

    @Test func aSameDaySameAmountExpenseFromTheAccountIsAPossibleDuplicate() throws {
        #expect(NativeEntryDuplicate.match(draft("12.50"), book: book)?.id == existing.id)
        #expect(NativeEntryDuplicate.match(draft("12.51"), book: book) == nil)
        #expect(
            NativeEntryDuplicate.match(draft("12.50", day: try .init(year: 2026, month: 9, day: 25)), book: book) == nil
        )
        var income = draft("12.50"); income.kind = .income
        #expect(NativeEntryDuplicate.match(income, book: book) == nil)
    }

    @Test func anEditOfTheRecordAndAnUntouchedRepeatRaiseNoHint() throws {
        var edit = draft("12.50"); edit.original = existing
        #expect(NativeEntryDuplicate.match(edit, book: book) == nil)
        var copy = draft("12.50"); copy.repeatedEvent = existing
        #expect(NativeEntryDuplicate.match(copy, book: book) == nil)
        var changed = draft("12.50", day: fixture.day); changed.repeatedEvent = existing; changed.note = "Second"
        #expect(NativeEntryDuplicate.match(changed, book: book) == nil)
    }
}
