import CostOfLifeCore
import Testing

@Suite struct FinancialReportBoundaryTests {
    @Test func missingBankDateAndEmptySelectionsHaveDifferentCoverage() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("10")
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(context: context, ledger: book)
        let period = try FinancialDateRange(start: base.day, end: base.day)
        let missing = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period, dateBasis: .bankBooking)),
            currentReadBasis: base.basis)
        #expect(missing.coverage != .complete)
        #expect(missing.value?.totals.savingsRate == nil)
        var selection = FinancialReportSelection()
        selection.purposes = [.income]
        let empty = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: period, selection: selection)),
            currentReadBasis: base.basis)
        #expect(empty.coverage == .complete)
        #expect(empty.value?.rows.isEmpty == true)
    }
    @Test func unknownExchangeRateKeepsTheRowAndCoverageGap() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("10")
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .eur)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: book),
                query: .init(period: .init(start: base.day, end: base.day))), currentReadBasis: base.basis)
        #expect(result.value?.rows.count == 1)
        #expect(result.value?.rows.first?.value == nil)
        #expect(result.coverage != .complete)
    }
    @Test func categoryDescendantsFilterSplitsBeforeGrouping() throws {
        let base = try FinancialEngineFixture()
        let original = try base.expense("100")
        let component = try #require(original.components.first)
        let parent = try Category(metadata: base.metadata, name: "Parent")
        let child = try Category(
            metadata: base.metadata, name: "Child", parent: .init(spaceID: base.metadata.spaceID, id: parent.id))
        let selected = try ClassificationSplit(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            amount: Money("40", currency: .usd), category: .init(spaceID: base.metadata.spaceID, id: child.id))
        let other = try ClassificationSplit(
            metadata: base.metadata, component: selected.component, amount: Money("60", currency: .usd))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements, classifications: [selected, other]))
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event], catalog: .init(categories: [parent, child]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selection = FinancialReportSelection()
        selection.categories = [.init(spaceID: base.metadata.spaceID, id: parent.id)]
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: book),
                query: .init(period: .init(start: base.day, end: base.day), selection: selection)),
            currentReadBasis: base.basis)
        let report = try #require(result.value)
        #expect(report.rows.count == 1)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal("40"))))
        #expect(try report.grouped(by: .category).first?.netSpending == report.totals.netSpending)
    }
    @Test func periodComparisonHasNoPercentageFromZero() throws {
        let base = try FinancialEngineFixture()
        let end = try base.day.adding(days: 1)
        let event = try base.expense("120", on: end)
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: end, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(context: context, ledger: book)
        let old = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: base.day, end: base.day))),
            currentReadBasis: base.basis)
        let next = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: end, end: end))), currentReadBasis: base.basis)
        let result = try FinancialReportEngine.compare(previous: old, current: next, currentReadBasis: base.basis)
        #expect(result.value?.relativeChange == nil)
        #expect(result.value?.change.value == (try ExactRational(ExactDecimal("120"))))
        #expect(result.value?.sameDuration == true)
    }
}

extension FinancialReportBoundaryTests {
    @Test func anUnselectedMissingDateCannotChangeCoverage() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let expense = try base.expense("20")
        let dated = try LedgerEvent(
            id: expense.id, metadata: expense.metadata,
            dates: .init(financialDate: base.day, bank: .init(booking: base.day)), content: expense.content)
        let accounts = fixture.read.funding.records.accounts
        let units = fixture.read.funding.records.units
        let unrelated = try #require(fixture.read.funding.records.events.first)
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: accounts, units: units,
            openings: [base.opening], events: [dated, unrelated])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selected = FinancialReportSelection()
        selected.accounts = [.init(spaceID: base.metadata.spaceID, id: base.account.id)]
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(
                    period: .init(start: base.day, end: base.day), dateBasis: .bankBooking, selection: selected)),
            currentReadBasis: base.basis)
        #expect(result.coverage == .complete)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("20"))))
    }
}
