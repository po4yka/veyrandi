import Foundation
import Testing
import VeyrandiApplication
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
        let result = try query.results(
            in: book, locale: Locale(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        #expect(result.map(\.id) == [fixture.expense.id])
        #expect(book.events.count == 3)
    }

    @Test("Mixed text remains searchable with amounts hidden")
    func mixedText() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = "table 24"
        #expect(
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: true, today: fixture.today
            )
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
            try query.results(in: book, locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
                .map(\.id) == [fixture.income.id])
        query.start = try FinancialDate(year: 2026, month: 9, day: 25)
        #expect(
            try query.results(in: book, locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
                .isEmpty)
    }

    @Test(
        "Original amounts respect locale, currency and hidden mode",
        arguments: ["12.50", "EUR 12.50", "€12.50", "USD 12.50", "12.500"])
    func originalAmounts(term: String) throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = term
        let visible = try query.results(
            in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        #expect(visible.map(\.id) == (["USD 12.50", "12.500"].contains(term) ? [] : [fixture.expense.id]))
        #expect(
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: true, today: fixture.today
            ).isEmpty)
        query.text = "12,50"
        #expect(
            try query.results(
                in: fixture.book(), locale: .init(identifier: "ru_RU"), amountsHidden: false, today: fixture.today
            )
            .map(\.id) == [fixture.expense.id])
    }

    @Test("Foreign scope and backwards date ranges are rejected")
    func invalidContext() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.account = .init(spaceID: SpaceID(), id: fixture.unit.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }
        query.account = nil
        query.start = try FinancialDate(year: 2026, month: 10, day: 1)
        query.end = try FinancialDate(year: 2026, month: 9, day: 30)
        #expect(throws: DomainValidationError.invalidValue("transaction date range")) {
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }
    }

    @Test("Tag, payee and day filters intersect with the other filters")
    func tagPayeeDay() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        query.tag = .init(spaceID: fixture.space, id: fixture.tag.id)
        #expect(
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
                == [fixture.expense.id])
        query = NativeTransactionQuery()
        query.payee = .init(spaceID: fixture.space, id: fixture.payee.id)
        #expect(
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
                == [fixture.expense.id])
        query = NativeTransactionQuery()
        query.day = fixture.future.dates.financialDate
        #expect(
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
                == [fixture.future.id])
        query.text = "Salary"
        #expect(try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
    }

    @Test("Search reads the current tag name")
    func tagSearch() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = "holiday"
        #expect(
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today
            ).map(\.id) == [fixture.expense.id])
    }

    @Test("Foreign tag and payee references are rejected")
    func foreignTagAndPayee() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.tag = .init(spaceID: SpaceID(), id: fixture.tag.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }
        query = NativeTransactionQuery()
        query.payee = .init(spaceID: SpaceID(), id: fixture.payee.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try query.results(
                in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }
    }

    @Test("Amount bounds match one original currency and stop while amounts are hidden")
    func amountBounds() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        query.minimumAmount = try Money("12.50", currency: .eur)
        query.maximumAmount = try Money("100", currency: .eur)
        #expect(
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
                == [fixture.expense.id])
        // A bound never converts: no record has a USD amount.
        query.minimumAmount = try Money("1", currency: .usd)
        query.maximumAmount = nil
        #expect(try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        // Hidden mode cannot disclose an amount through the result set or its count.
        #expect(try query.results(in: book, locale: locale, amountsHidden: true, today: fixture.today).count == 3)
        query.minimumAmount = try Money("100", currency: .eur)
        query.maximumAmount = try Money("10", currency: .eur)
        #expect(throws: DomainValidationError.invalidValue("transaction amount range")) {
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        }
    }

    @Test("State separates recorded, future, draft and planned results")
    func stateFilter() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        query.state = .recorded
        #expect(
            try Set(query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id))
                == [fixture.expense.id, fixture.income.id])
        query.state = .future
        #expect(
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
                == [fixture.future.id])
        for state in [NativeTransactionQuery.State.draft, .planned] {
            query.state = state
            #expect(try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        }
    }

    @Test("Each applied filter is listed once and removes alone")
    func appliedFilters() throws {
        let fixture = try TransactionQueryFixture()
        var query = NativeTransactionQuery()
        query.text = "lunch"
        #expect(query.appliedFilters(amountsHidden: false).isEmpty)
        query.tag = .init(spaceID: fixture.space, id: fixture.tag.id)
        query.state = .recorded
        query.day = fixture.today
        query.minimumAmount = try Money("1", currency: .eur)
        #expect(query.appliedFilters(amountsHidden: false) == [.tag, .amount, .state, .day])
        #expect(query.appliedFilters(amountsHidden: true) == [.tag, .state, .day])
        query.remove(.amount)
        #expect(query.minimumAmount == nil && query.maximumAmount == nil)
        query.remove(.day)
        #expect(query.day == nil && query.tag != nil && query.text == "lunch")
    }

    @Test("Summary totals keep each currency and follow the report rules")
    func totals() throws {
        let fixture = try TransactionQueryFixture()
        let totals = try NativeTransactionTotals(records: [
            fixture.expense, fixture.income, fixture.refund, fixture.transfer, fixture.excluded, fixture.foreign,
        ])
        let expected: [NativeTransactionTotals.Line] = try [
            .init(
                income: Money("1250", currency: .eur), expense: Money("9.50", currency: .eur),
                difference: Money("1240.50", currency: .eur)),
            .init(
                income: Money("0", currency: .usd), expense: Money("7", currency: .usd),
                difference: Money("-7", currency: .usd)),
        ]
        #expect(totals.lines == expected)
        #expect(try NativeTransactionTotals(records: [fixture.transfer]).lines.isEmpty)
    }

    @Test("Results group records by financial day, newest first, with each day's totals")
    func dayGroups() throws {
        let fixture = try TransactionQueryFixture()
        let days = try NativeTransactionQuery().days(
            in: fixture.book(), locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        #expect(days.map(\.date) == [fixture.future.dates.financialDate, fixture.today])
        #expect(days[1].records.count == 2)
        let difference = try Money("1237.50", currency: .eur)
        #expect(days[1].totals.lines.first?.difference == difference)
    }

    @Test("Planned rows are open payments that match the filters, and only under the Planned state")
    func plannedRows() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.plannedBook()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        #expect(try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        query.state = .planned
        let rows = try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        #expect(rows.first?.name == "Rent")
        #expect(rows.allSatisfy { $0.isOpen })
        query.text = "rent"
        #expect(try !query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        query.text = "groceries"
        #expect(try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        query.text = ""
        query.currency = .usd
        #expect(try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        query.currency = .eur
        query.tag = .init(spaceID: fixture.space, id: fixture.tag.id)
        #expect(try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        // An amount lookup stays silent in hidden mode, so a planned amount is not disclosed.
        query.tag = nil
        query.text = "900"
        #expect(try !query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
        #expect(try query.plans(in: book, locale: locale, amountsHidden: true, today: fixture.today).isEmpty)
    }

    @Test("Recent searches keep five per space and hide amounts while amounts are hidden")
    func recentSearches() {
        var state = TransactionsPresentation()
        let space = SpaceID()
        let other = SpaceID()
        for text in ["one", "two", "three", "four", "five", "six", " ONE "] {
            state.rememberSearch(text, space: space, amountsHidden: false)
        }
        #expect(state.recentSearches(space: space, amountsHidden: false) == ["ONE", "six", "five", "four", "three"])
        #expect(state.recentSearches(space: other, amountsHidden: false).isEmpty)
        state.rememberSearch("  ", space: space, amountsHidden: false)
        state.rememberSearch("12.50", space: space, amountsHidden: false)
        #expect(state.recentSearches(space: space, amountsHidden: false).first == "12.50")
        #expect(state.recentSearches(space: space, amountsHidden: true).first == "ONE")
        state.rememberSearch("99", space: space, amountsHidden: true)
        #expect(!state.recentSearches(space: space, amountsHidden: false).contains("99"))
        state.removeRecentSearch("ONE", space: space)
        #expect(!state.recentSearches(space: space, amountsHidden: false).contains("ONE"))
        state.clearRecentSearches(space: space)
        #expect(state.recentSearches(space: space, amountsHidden: false).isEmpty)
    }
}

private struct TransactionQueryFixture {
    let space = SpaceID()
    let today: FinancialDate
    let unit: AccountUnit
    let usdUnit: AccountUnit
    let account: Account
    let tag: VeyrandiCore.Tag
    let payee: Counterparty
    let expense: LedgerEvent
    let income: LedgerEvent
    let future: LedgerEvent
    let refund: LedgerEvent
    let transfer: LedgerEvent
    let excluded: LedgerEvent
    let foreign: LedgerEvent
    private let metadata: RecordMetadata

    init() throws {
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        self.metadata = metadata
        account = try Account(metadata: metadata, name: "Checking", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        usdUnit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        tag = try VeyrandiCore.Tag(metadata: metadata, name: "Holiday")
        payee = try Counterparty(metadata: metadata, name: "Corner shop")
        let eventSpace = space
        let eventUnit = unit
        let usd = usdUnit
        let tagReference = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: tag.id)
        let payeeReference = ScopedReference<Counterparty>(spaceID: space, id: payee.id)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        today = day
        let later = try FinancialDate(year: 2026, month: 10, day: 5)
        func event(
            _ purpose: ComponentPurpose, _ amount: String, _ note: String, on date: FinancialDate? = nil,
            unit: AccountUnit? = nil, tagged: ScopedReference<VeyrandiCore.Tag>? = nil,
            payee: ScopedReference<Counterparty>? = nil, excluded: Bool = false
        ) throws -> LedgerEvent {
            let unit = unit ?? eventUnit
            let money = try Money(amount, currency: unit.currency)
            let component = try EventComponent(
                metadata: metadata, purpose: purpose, amount: money, counterparty: payee)
            let inflow = [ComponentPurpose.income, .refund].contains(purpose)
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: eventSpace, id: component.id), unit: unit,
                amount: inflow ? money : money.negated())
            let id = EntityID<LedgerEvent>()
            let links = try tagged.map {
                [try TagLink(target: .event(.init(spaceID: eventSpace, id: id)), tag: $0)]
            }
            return try LedgerEvent(
                id: id, metadata: metadata, dates: .init(financialDate: date ?? day, recordedAt: instant),
                content: .init(
                    components: [component], movements: [movement], tagLinks: links ?? [],
                    annotations: .init(note: note, excludedFromReports: excluded)))
        }
        expense = try event(
            .expense, "12.50", "Café lunch table 24", tagged: tagReference, payee: payeeReference)
        income = try event(.income, "1250", "Salary")
        future = try event(.expense, "500", "Dentist", on: later)
        refund = try event(.refund, "3", "Returned")
        transfer = try event(.depositExposure, "40", "Deposit")
        excluded = try event(.expense, "99", "Left out", excluded: true)
        foreign = try event(.expense, "7", "Abroad", unit: usd)
    }

    func book() throws -> LedgerBook {
        try LedgerBook(
            spaceID: space, accounts: [account], units: [unit, usdUnit], events: [expense, income, future],
            catalog: .init(counterparties: [payee], tags: [tag]))
    }

    func plannedBook() throws -> LedgerBook {
        let terms = try RecurrenceTerms(
            metadata: metadata, effective: .init(start: today, end: today.adding(days: 365)),
            settings: .init(
                schedule: .monthly(every: 1, day: 28), clock: .init(timeZoneIdentifier: "Asia/Tbilisi")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Rent", terms: [.init(spaceID: space, id: terms.id)])
        let plan = try RepeatingPaymentPlan(
            payment: .init(metadata: metadata, rule: .init(spaceID: space, id: rule.id)), rule: rule,
            terms: [
                .init(
                    recurrence: .init(terms: terms, anchor: today), amount: Money("900", currency: .eur),
                    isEstimate: false, account: .init(spaceID: space, id: unit.id), category: nil, note: nil)
            ])
        return try LedgerBook(
            spaceID: space, accounts: [account], units: [unit, usdUnit], events: [expense],
            catalog: .init(counterparties: [payee], tags: [tag]), planning: .init(repeatingPayments: [plan]))
    }
}
