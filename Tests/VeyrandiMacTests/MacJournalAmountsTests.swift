import Foundation
import Testing
import VeyrandiCore

struct MacJournalAmountsTests {
    @Test func expensesKeepTheirFullComponentAmountAndOriginalCurrency() throws {
        let metadata = try RecordMetadata(spaceID: .init(), createdAt: Date())
        let components = try [
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("3.25", currency: .usd)),
            EventComponent(metadata: metadata, purpose: .fee, amount: Money("1", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("2.75", currency: .usd)),
        ]
        let expected = try [Money("-100", currency: .eur), Money("-6", currency: .usd)]
        #expect(MacJournalAmounts.expenses(in: components) == expected)
    }

    @Test func aBackdatedExpenseStaysBelowTheSameAmountFromAnotherAccount() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_251_200)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let bank = try Account(metadata: metadata, name: "Bank", type: .bank)
        let card = try Account(metadata: metadata, name: "Card", type: .bank)
        let units = try [bank, card].map {
            try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: $0.id), currency: .eur)
        }
        func expense(_ unit: AccountUnit, day: Int, created: Date) throws -> LedgerEvent {
            let record = try RecordMetadata(spaceID: space, createdAt: created)
            let money = try Money("10", currency: .eur)
            let component = try EventComponent(metadata: record, purpose: .expense, amount: money)
            let movement = try AccountMovement(
                metadata: record, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: money.negated())
            return try LedgerEvent(
                metadata: record,
                dates: .init(financialDate: .init(year: 2026, month: 9, day: day), recordedAt: created),
                content: .init(components: [component], movements: [movement]))
        }
        let current = try expense(units[0], day: 24, created: instant)
        let earlier = try expense(units[1], day: 23, created: instant.addingTimeInterval(60))
        let book = try LedgerBook(spaceID: space, accounts: [bank, card], units: units, events: [earlier, current])
        let names = MacJournalNames(book)
        let sorted = MacJournalAmounts.expenseEvents(in: book.events)
        #expect(sorted.map(\.id) == [current.id, earlier.id])
        #expect(sorted.map { names.detail($0) } == ["Bank", "Card"])
    }
}
