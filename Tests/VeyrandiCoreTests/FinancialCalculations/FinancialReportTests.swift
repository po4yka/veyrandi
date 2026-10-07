import Testing
import VeyrandiCore

@Suite struct FinancialReportTests {
    @Test func selectedRowsAndTotalsShareTheSameActuals() throws {
        let base = try FinancialEngineFixture()
        let expense = try base.expense("120")
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [expense])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day)))
        let result = try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        #expect(result.value?.totals.netSpending.value == (try ExactRational(ExactDecimal("120"))))
        let sources = try #require(result.value).drillDown
        #expect(sources.count == 1)
        #expect(sources.first?.original == (try Money("120", currency: .usd)))
        #expect(sources.first?.share == .one)
    }
}
