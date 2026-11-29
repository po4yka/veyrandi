import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalyticsInputAccountOrderTests {
    private struct Ledger {
        let fixture: NativeEntryFixture
        let food: VeyrandiCore.Category
        var book: LedgerBook

        init() throws {
            fixture = try NativeEntryFixture()
            food = try .init(metadata: fixture.source.metadata, name: "Food", color: .housing)
            book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            book = try book.applying(fixture.command("categories", [.category(food)]), at: fixture.instant).book
        }

        mutating func expense(_ amount: String, on date: FinancialDate, unit: AccountUnit) throws {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: date, kind: .expense)
            draft.source = .init(spaceID: fixture.space, id: unit.id)
            draft.category = .init(spaceID: fixture.space, id: food.id)
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
            book = try book.applying(prepared.command, at: fixture.instant).book
        }

        func input(today: FinancialDate, filter: NativeAnalyticsFilter = .init()) throws -> NativeAnalyticsInput {
            try .init(
                read: fixture.read(book), scope: .init(range: .month, containing: today, firstWeekday: 1),
                today: today, reportingCurrency: .eur, filter: filter)
        }
    }

    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    @Test func accountsAreOrderedByLargestSpendingFirst() throws {
        var ledger = try Ledger()
        try ledger.expense("10", on: day(9, 8), unit: ledger.fixture.sourceUnit)
        try ledger.expense("30", on: day(9, 9), unit: ledger.fixture.destinationUnit)
        let report = try NativeAnalyticsProjection.calculate(ledger.input(today: day(9, 22)))
        #expect(report.accounts.map(\.name) == ["Destination", "Source"])
    }

    @Test func accountsWithEqualSpendingAreOrderedByName() throws {
        var ledger = try Ledger()
        try ledger.expense("20", on: day(9, 8), unit: ledger.fixture.sourceUnit)
        try ledger.expense("20", on: day(9, 9), unit: ledger.fixture.destinationUnit)
        let report = try NativeAnalyticsProjection.calculate(ledger.input(today: day(9, 22)))
        #expect(report.accounts.map(\.name) == ["Destination", "Source"])
    }

    @Test func filterCountsAndEmptinessFollowTheSelectedParts() throws {
        var filter = NativeAnalyticsFilter()
        #expect(filter.isEmpty)
        filter.account = EntityID<Account>()
        #expect(!filter.isEmpty && filter.count == 1)
        filter.period = try FinancialDateRange(start: day(9, 1), end: day(9, 30))
        filter.category = EntityID<VeyrandiCore.Category>()
        #expect(filter.count == 3)
    }

    @Test func inputsCompareAndHashByBasisScopeDayCurrencyAndFilter() throws {
        let ledger = try Ledger()
        let today = try day(9, 22)
        let first = try ledger.input(today: today), same = try ledger.input(today: today)
        #expect(first == same)
        #expect(first.hashValue == same.hashValue)
        var filter = NativeAnalyticsFilter()
        filter.account = ledger.fixture.source.id
        let filtered = try ledger.input(today: today, filter: filter)
        #expect(first != filtered)
        #expect(Set([first, same, filtered]).count == 2)
    }
}
