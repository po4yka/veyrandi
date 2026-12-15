import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPresentation
@testable import VeyrandiUI

@Suite("Native transaction investigation")
struct NativeTransactionQueryTests {
    @Test("Only a single day with one currency and one direction can share its summary with the date")
    func singleDayTotal() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        var query = NativeTransactionQuery()
        let locale = Locale(identifier: "en_US")
        let all = try query.investigate(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        #expect(!all.hasSingleDayTotal)
        query.text = "CAFÉ"
        let cafe = try query.investigate(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        #expect(cafe.hasSingleDayTotal)
        #expect(cafe.totals.lines == cafe.days.first?.totals.lines)
    }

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

    @Test("A report opens only its source records and search stays within them")
    func reportSelection() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        var query = NativeTransactionQuery()
        let locale = Locale(identifier: "en_US")
        query.eventIDs = [fixture.expense.id]
        let subset = try query.investigate(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        #expect(subset.days.flatMap(\.records).map(\.id) == [fixture.expense.id])
        #expect(subset.totals.lines == subset.days.first?.totals.lines)
        query.text = "CAFÉ"
        query.eventIDs = []
        let empty = try query.investigate(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        #expect(empty.days.isEmpty && empty.totals.lines.isEmpty)
    }

    @Test("The month scopes the list until Search or a date filter takes over")
    func monthScope() throws {
        let month = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 30))
        let scoped = NativeTransactionQuery().scoped(to: month, searching: false)
        #expect(scoped.start == month.start && scoped.end == month.end)
        #expect(NativeTransactionQuery().scoped(to: month, searching: true) == NativeTransactionQuery())
        var dated = NativeTransactionQuery()
        dated.start = try FinancialDate(year: 2026, month: 8, day: 3)
        #expect(dated.scoped(to: month, searching: false) == dated)
        var planned = NativeTransactionQuery()
        planned.state = .planned
        #expect(planned.scoped(to: month, searching: false) == planned)
    }

    @Test("A new month replaces date filters and preserves the investigation")
    func replaceDateFilters() throws {
        var presentation = TransactionsPresentation()
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        presentation.query.day = day
        presentation.query.start = day
        presentation.query.end = day
        presentation.query.currency = .eur
        presentation.query.text = "Coffee"
        presentation.selectMonth(Date(timeIntervalSince1970: 0))
        var expected = NativeTransactionQuery()
        expected.currency = .eur
        expected.text = "Coffee"
        #expect(presentation.query == expected)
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
        query.minimumAmount = try Money("1", currency: .usd)
        query.maximumAmount = nil
        #expect(try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).isEmpty)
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

}

extension NativeTransactionQueryTests {
    @Test("With a Category filter the totals count the share of that category in a split record")
    func categoryShareTotals() throws {
        let fixture = try TransactionQueryFixture()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let other = try VeyrandiCore.Category(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: instant), name: "Food", color: .housing)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit, fixture.usdUnit],
            events: [fixture.expense],
            catalog: .init(
                categories: [fixture.category, other], counterparties: [fixture.payee], tags: [fixture.tag]))
        let housing = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: fixture.category.id)
        let food = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: other.id)
        let command = try NativeRecordSplit.prepare(
            fixture.expense,
            parts: [
                .init(amount: Money("7.50", currency: .eur), category: housing),
                .init(amount: Money("5", currency: .eur), category: food),
            ], book: book, deviceID: UUID(), operationID: UUID(), at: instant)
        let split = try book.applying(command, at: instant).book
        var query = NativeTransactionQuery()
        query.category = housing
        let time = try #require(
            NativeLifeTime(settings: .init(payPerHour: Money("5", currency: .eur)), jobs: [], rates: nil))
        let results = try query.investigate(
            in: split, locale: Locale(identifier: "en_US"), amountsHidden: false, today: fixture.today,
            lifeTime: .init(time: time, refunds: .init(events: split.events)))
        #expect(try results.days.first?.totals.life?.expense == ExactRational(ExactDecimal("1.5")))
        #expect(results.count == 1)
        #expect(results.totals.lines.map(\.expense) == [try Money("7.50", currency: .eur)])
        #expect(results.days.first?.totals.lines.map(\.expense) == [try Money("7.50", currency: .eur)])
        query.category = nil
        let all = try query.investigate(
            in: split, locale: Locale(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        #expect(all.totals.lines.map(\.expense) == [try Money("12.50", currency: .eur)])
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

    @Test("One investigation returns the day groups, the count and the totals of the same records")
    func investigation() throws {
        let fixture = try TransactionQueryFixture()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        query.state = .recorded
        let results = try query.investigate(
            in: fixture.book(), locale: locale, amountsHidden: false, today: fixture.today)
        #expect(results.days.map(\.id) == [fixture.today])
        #expect(results.count == 2 && results.plans.isEmpty)
        #expect(results.totals == results.days[0].totals)
        query.state = .planned
        let planned = try query.investigate(
            in: fixture.plannedBook(), locale: locale, amountsHidden: false, today: fixture.today)
        #expect(planned.days.isEmpty && !planned.plans.isEmpty)
    }

    @Test("An amount lookup is known from the text, and a filter is identified by its name")
    func lookupAndFilterIdentity() {
        var query = NativeTransactionQuery()
        query.text = "EUR 12.50"
        #expect(query.isAmountLookup)
        query.text = "lunch 12"
        #expect(!query.isAmountLookup)
        #expect(NativeTransactionQuery.Filter.amount.id == "amount")
    }

    @Test("Each filter removes only its own value")
    func removeEachFilter() throws {
        let fixture = try TransactionQueryFixture()
        var full = NativeTransactionQuery()
        full.account = .init(spaceID: fixture.space, id: fixture.unit.id)
        full.purpose = .expense
        full.category = .init(spaceID: fixture.space, id: fixture.category.id)
        full.currency = .eur
        full.tag = .init(spaceID: fixture.space, id: fixture.tag.id)
        full.payee = .init(spaceID: fixture.space, id: fixture.payee.id)
        full.start = fixture.today
        full.end = fixture.today
        full.minimumAmount = try Money("1", currency: .eur)
        full.state = .recorded
        full.day = fixture.today
        let applied = full.appliedFilters(amountsHidden: false)
        #expect(applied.count == 10)
        for filter in applied {
            var query = full
            query.remove(filter)
            #expect(query.appliedFilters(amountsHidden: false) == applied.filter { $0 != filter })
        }
    }

    @Test("Text finds a payee, an amount lookup takes a currency after the number, and one bound is enough")
    func payeeSuffixAndOneBound() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let locale = Locale(identifier: "en_US")
        func ids(_ query: NativeTransactionQuery) throws -> [EntityID<LedgerEvent>] {
            try query.results(in: book, locale: locale, amountsHidden: false, today: fixture.today).map(\.id)
        }
        var query = NativeTransactionQuery()
        query.text = "corner shop"
        #expect(try ids(query) == [fixture.expense.id])
        query.text = "12.50 EUR"
        #expect(try ids(query) == [fixture.expense.id])
        query.text = ""
        query.maximumAmount = try Money("13", currency: .eur)
        #expect(try ids(query) == [fixture.expense.id])
        query.maximumAmount = nil
        query.minimumAmount = try Money("1000", currency: .eur)
        #expect(try ids(query) == [fixture.income.id])
        query.minimumAmount = nil
        query.category = .init(spaceID: fixture.space, id: fixture.category.id)
        #expect(try ids(query).isEmpty, "No record of the fixture has this category.")
    }

    @Test("Planned rows follow the account, the category and the end date of the query")
    func plannedRowTerms() throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.plannedBook()
        let locale = Locale(identifier: "en_US")
        func rows(_ query: NativeTransactionQuery) throws -> [NativeOccurrence] {
            try query.plans(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        }
        var query = NativeTransactionQuery()
        query.state = .planned
        query.text = "housing"
        #expect(try !rows(query).isEmpty)
        query.text = ""
        query.category = .init(spaceID: fixture.space, id: fixture.category.id)
        query.account = .init(spaceID: fixture.space, id: fixture.unit.id)
        #expect(try !rows(query).isEmpty)
        query.account = .init(spaceID: fixture.space, id: fixture.usdUnit.id)
        #expect(try rows(query).isEmpty)
        query.account = nil
        query.start = fixture.today
        query.end = fixture.today
        #expect(try rows(query).isEmpty, "The first payment is after the end of this range.")
        query.start = nil
        query.end = nil
        query.minimumAmount = try Money("1", currency: .eur)
        #expect(try rows(query).isEmpty, "A planned payment does not answer an amount range.")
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

extension NativeTransactionQueryTests {
    @Test("The summary of the root gives a currency with only a transfer a line of zeros")
    func transferOnlyCurrency() throws {
        let fixture = try TransactionQueryFixture()
        let zero = try Money("0", currency: .eur)
        #expect(
            try NativeTransactionTotals(records: [fixture.transfer], everyCurrency: true).lines
                == [.init(income: zero, expense: zero, difference: zero)])
    }
}

struct TransactionQueryFixture {
    let space = SpaceID()
    let today: FinancialDate
    let unit: AccountUnit
    let usdUnit: AccountUnit
    let account: Account
    let tag: VeyrandiCore.Tag
    let payee: Counterparty
    let category: VeyrandiCore.Category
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
        category = try VeyrandiCore.Category(metadata: metadata, name: "Housing", color: .housing)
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
            payment: .init(metadata: metadata, direction: .payable, rule: .init(spaceID: space, id: rule.id)),
            rule: rule,
            terms: [
                .init(
                    recurrence: .init(terms: terms, anchor: today), amount: Money("900", currency: .eur),
                    isEstimate: false, account: .init(spaceID: space, id: unit.id),
                    category: .init(spaceID: space, id: category.id), note: nil)
            ])
        return try LedgerBook(
            spaceID: space, accounts: [account], units: [unit, usdUnit], events: [expense],
            catalog: .init(categories: [category], counterparties: [payee], tags: [tag]),
            planning: .init(repeatingPayments: [plan]))
    }
}

extension NativeTransactionQueryTests {
    @Test func aCancelledSearchDoesNotReturnAnOlderMatch() async throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let outcome = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            var query = NativeTransactionQuery()
            query.text = "CAFÉ"
            return try query.results(
                in: book, locale: .init(identifier: "en_US"), amountsHidden: false, today: fixture.today)
        }.result
        #expect(throws: CancellationError.self) { try outcome.get() }
    }
}
