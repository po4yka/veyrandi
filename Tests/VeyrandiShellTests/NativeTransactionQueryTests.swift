import Foundation
import Testing
import VeyrandiCore
import VeyrandiUI

@Suite("Native transaction investigation")
struct NativeTransactionQueryTests {
    @Test("Search accepted notes without changing the ledger")
    func noteSearch() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        var query = NativeTransactionQuery()
        query.text = "CAFÉ"
        let result = try query.results(in: book, locale: Locale(identifier: "en_US"), amountsHidden: false)
        #expect(result.map(\.id) == [fixture.expense.id])
        #expect(book.events.count == 2)
    }

    @Test("Mixed text remains searchable with amounts hidden")
    func mixedText() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = "table 24"
        #expect(
            try query.results(in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: true)
                .map(\.id) == [fixture.expense.id])
    }

    @Test("Filters intersect and use financial dates")
    func intersectingFilters() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        var query = NativeTransactionQuery()
        query.account = .init(spaceID: fixture.space, id: fixture.unit.id)
        query.purpose = .income
        query.currency = .eur
        #expect(
            try query.results(in: book, locale: .init(identifier: "en_US"), amountsHidden: false)
                .map(\.id) == [fixture.income.id])
        query.start = try FinancialDate(year: 2026, month: 9, day: 25)
        #expect(try query.results(in: book, locale: .init(identifier: "en_US"), amountsHidden: false).isEmpty)
    }

    @Test(
        "Original amounts respect locale, currency and hidden mode",
        arguments: ["12.50", "EUR 12.50", "€12.50", "USD 12.50", "12.500"])
    func originalAmounts(term: String) throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = term
        let visible = try query.results(in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false)
        #expect(visible.map(\.id) == (["USD 12.50", "12.500"].contains(term) ? [] : [fixture.expense.id]))
        #expect(try query.results(in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: true).isEmpty)
        query.text = "12,50"
        #expect(
            try query.results(in: fixture.book(), locale: .init(identifier: "ru_RU"), amountsHidden: false)
                .map(\.id) == [fixture.expense.id])
    }

    @Test("Foreign scope and backwards date ranges are rejected")
    func invalidContext() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.account = .init(spaceID: SpaceID(), id: fixture.unit.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try query.results(in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false)
        }
        query.account = nil
        query.start = try FinancialDate(year: 2026, month: 10, day: 1)
        query.end = try FinancialDate(year: 2026, month: 9, day: 30)
        #expect(throws: DomainValidationError.invalidValue("transaction date range")) {
            try query.results(in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false)
        }
    }
}

private struct TransactionQueryFixture {
    let space = SpaceID()
    let unit: AccountUnit
    let account: Account
    let expense: LedgerEvent
    let income: LedgerEvent

    init() throws {
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        account = try Account(metadata: metadata, name: "Checking", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let eventSpace = space
        let eventUnit = unit
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        func event(_ purpose: ComponentPurpose, _ amount: String, _ note: String) throws -> LedgerEvent {
            let money = try Money(amount, currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: eventSpace, id: component.id), unit: eventUnit,
                amount: purpose == .expense ? money.negated() : money)
            return try LedgerEvent(
                metadata: metadata, dates: .init(financialDate: day, recordedAt: instant),
                content: .init(components: [component], movements: [movement], annotations: .init(note: note)))
        }
        expense = try event(.expense, "12.50", "Café lunch table 24")
        income = try event(.income, "1250", "Salary")
    }

    func book() throws -> LedgerBook {
        try LedgerBook(spaceID: space, accounts: [account], units: [unit], events: [expense, income])
    }
}
