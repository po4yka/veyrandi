import Testing
import VeyrandiCore

struct BudgetCashFundingTests {
    @Test func allocationInsideBudgetPeriodCountsAndDisjointAllocationIsIgnored() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [
            try scenario.allocation("300", period: scenario.range(10, 20)),
            try scenario.allocation("200", period: scenario.range(1, 30, month: 11)),
        ]
        let result = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(result.value?.first?.capacity?.value == (try rational("300")))
        #expect(result.value?.first?.remaining?.value == (try rational("300")))
        #expect(result.gaps.isEmpty)
    }

    @Test func overlappingAllocationCannotBeAttributedAndLeavesCapacityUnknown() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [
            try scenario.allocation(
                "300",
                period: FinancialDateRange(
                    start: FinancialDate(year: 2026, month: 9, day: 20),
                    end: FinancialDate(year: 2026, month: 10, day: 10)))
        ]
        let result = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(result.value?.first?.capacity == nil)
        #expect(result.gaps.contains { $0.hasPrefix("budget funding period") })
    }

    @Test func periodlessAllocationCannotBeAttributedToAnotherBudgetPeriod() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        let result = try scenario.evaluate(budgetDates: scenario.range(1, 30, month: 11))
        #expect(result.value?.first?.capacity == nil)
        #expect(result.gaps.contains { $0.hasPrefix("budget funding period") })
    }

    @Test func periodlessAllocationCountsInTheCutoffPeriod() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        let result = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(result.value?.first?.capacity?.value == (try rational("300")))
        #expect(result.gaps.isEmpty)
    }
}
