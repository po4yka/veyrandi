import Foundation
import Testing
import VeyrandiCore

@Suite("Reports with and without imported history")
struct FinancialReportImportedHistoryTests {
    private let base: FinancialEngineFixture
    private let category: VeyrandiCore.Category
    private let origin: LedgerEventOrigin

    init() throws {
        base = try FinancialEngineFixture()
        category = try VeyrandiCore.Category(metadata: base.metadata, name: "Groceries", color: .housing)
        origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2025", quote: nil, inferred: [.category]))
    }

    private func event(
        _ amount: String, days: Int, purpose: ComponentPurpose = .expense, imported: Bool = false
    ) throws -> LedgerEvent {
        let space = base.metadata.spaceID
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: base.metadata, component: reference, unit: base.unit,
            amount: purpose == .income ? money : money.negated())
        let splits =
            purpose == .expense
            ? [
                try ClassificationSplit(
                    metadata: base.metadata, component: reference, amount: money,
                    category: .init(spaceID: space, id: category.id))
            ] : []
        return try LedgerEvent(
            metadata: base.metadata,
            dates: .init(financialDate: base.day.adding(days: days), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement], classifications: splits),
            origin: imported ? origin : nil)
    }

    private func report(
        _ events: [LedgerEvent], from start: Int = -400, includesImported: Bool = true
    ) throws -> FinancialCalculationResult<FinancialReport> {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit], openings: [base.opening],
            events: events, catalog: .init(categories: [category]))
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: 30), reportingCurrency: .usd)
        var selection = FinancialReportSelection()
        selection.includesImported = includesImported
        let query = try FinancialReportQuery(
            period: .init(start: base.day.adding(days: start), end: base.day.adding(days: 30)), selection: selection)
        return try FinancialReportEngine.calculate(
            .init(source: .init(context: context, ledger: ledger), query: query), currentReadBasis: base.basis)
    }

    @Test("A report without imported history equals the report of a book without the import")
    func withoutImportedHistory() throws {
        let current = try [event("10", days: 2), event("200", days: 3, purpose: .income)]
        let history = try [
            event("40", days: -1, imported: true), event("7.25", days: -90, imported: true),
            event("1000", days: -300, purpose: .income, imported: true),
        ]
        let without = try report(current)
        let excluded = try report(current + history, includesImported: false)
        let value = try #require(excluded.value)
        let expected = try #require(without.value)
        #expect(value.rows == expected.rows)
        #expect(value.totals == expected.totals)
        #expect(value.flowTotalsComplete == expected.flowTotalsComplete)
        #expect(try value.grouped(by: .category) == expected.grouped(by: .category))
        #expect(try value.grouped(by: .day) == expected.grouped(by: .day))
        #expect(excluded.gaps == without.gaps)
        #expect(!value.holdsImported)
        #expect(!expected.holdsImported)

        let included = try #require(try report(current + history).value)
        #expect(included.holdsImported)
        #expect(included.rows.count == expected.rows.count + 3)
        let expenses = ExactRational(try ExactDecimal("57.25"))
        let income = ExactRational(try ExactDecimal("1200"))
        #expect(included.totals.expenses.value == expenses)
        #expect(included.totals.income.value == income)
    }

    @Test("A period without an imported record does not hold imported history")
    func periodWithoutImportedRecords() throws {
        let events = try [event("10", days: 2), event("40", days: -90, imported: true)]
        #expect(try report(events, from: 0).value?.holdsImported == false)
        #expect(try report(events, from: -100).value?.holdsImported == true)
    }

    @Test("An event with an agent origin and no import is not imported history")
    func agentRecordIsNotHistory() throws {
        let agent = try LedgerEventOrigin(agent: "Laptop agent")
        let entry = try event("10", days: 2)
        let added = try LedgerEvent(
            id: entry.id, metadata: entry.metadata, dates: entry.dates, content: entry.content, origin: agent)
        let excluded = try #require(try report([added], includesImported: false).value)
        #expect(excluded.rows.count == 1)
        #expect(!excluded.holdsImported)
    }
}
