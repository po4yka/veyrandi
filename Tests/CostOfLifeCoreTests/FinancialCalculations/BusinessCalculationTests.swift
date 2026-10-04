import CostOfLifeCore
import Testing

@Suite struct BusinessCalculationTests {
    @Test func allocatedExpenseReducesProfitAndUserTaxUsesPositiveProfit() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("40")
        let component = try #require(event.components.first)
        let allocation = try BusinessAllocation(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: component.id),
            definition: .init(purpose: .expense, share: Money("30", currency: .usd)))
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = BusinessCalculationRead(
            source: try .init(context: context, ledger: book),
            period: try .init(start: base.day, end: base.day), allocations: [allocation])
        let result = try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        #expect(result.value?.profit.value == (try ExactRational(ExactDecimal("-30"))))
        #expect(result.value?.expenses.value == (try ExactRational(ExactDecimal("30"))))
    }
}
