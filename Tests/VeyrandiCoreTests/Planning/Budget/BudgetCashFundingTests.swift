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

    @Test func cardPurchaseReassignedToRepaymentReserveKeepsFullCapacity() throws {
        var scenario = try BudgetCashFundingFixture()
        let reserve = try FundingTarget(
            metadata: scenario.fixture.metadata, name: "Card reserve", definition: .init(purpose: .debtRepayment))
        let allocation = try scenario.allocation("100")
        scenario.allocations = [allocation]
        scenario.ledgerEvents = [try scenario.fixture.expense("40")]
        try scenario.reassign(allocation, "40", to: reserve)
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31)).value?.first
        #expect(period?.spending.value == (try rational("40")))
        #expect(period?.capacity?.value == (try rational("100")))
        #expect(period?.remaining?.value == (try rational("60")))
        #expect(period?.ratio == (try rational("40").divided(by: rational("100"))))
    }

    @Test func reassignmentToAnotherEnvelopeStillShrinksCapacity() throws {
        var scenario = try BudgetCashFundingFixture()
        let other = try FundingTarget(
            metadata: scenario.fixture.metadata, name: "Other", definition: .init(purpose: .envelope))
        let allocation = try scenario.allocation("100")
        scenario.allocations = [allocation]
        try scenario.reassign(allocation, "40", to: other)
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31)).value?.first
        #expect(period?.capacity?.value == (try rational("60")))
        #expect(period?.remaining?.value == (try rational("60")))
    }

    @Test func missingBalanceOfAnUnrelatedUnitKeepsCapacityKnown() throws {
        var scenario = try BudgetCashFundingFixture()
        _ = try scenario.addUnit(currency: .usd, opening: nil)
        scenario.allocations = [try scenario.allocation("300")]
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(period.value?.first?.capacity?.value == (try rational("300")))
        #expect(period.gaps.isEmpty)
    }

    @Test func missingBalanceOfTheAllocationSourceLeavesCapacityUnknown() throws {
        var scenario = try BudgetCashFundingFixture()
        let unit = try scenario.addUnit(currency: .usd, opening: nil)
        let source = ScopedReference<AccountUnit>(spaceID: scenario.fixture.metadata.spaceID, id: unit.id)
        scenario.allocations = [try scenario.allocation("300", source: .accountUnit(source))]
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(period.value?.first?.capacity == nil)
        #expect(period.gaps.contains { $0.hasPrefix("budget funding incomplete") })
    }

    @Test func conversionGapOfAnUnrelatedCurrencyKeepsCapacityKnown() throws {
        var scenario = try BudgetCashFundingFixture()
        _ = try scenario.addUnit(currency: .eur, opening: "50")
        scenario.allocations = [try scenario.allocation("300")]
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31))
        #expect(period.value?.first?.capacity?.value == (try rational("300")))
        #expect(period.gaps.isEmpty)
    }

    @Test func cashModeRejectsAPeriodLimit() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        scenario.limit = try Money("100", currency: .usd)
        #expect(throws: DomainValidationError.self) { try scenario.evaluate(budgetDates: scenario.range(1, 31)) }
    }

    @Test func cashModeRejectsRollover() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        scenario.rollover = .signed
        #expect(throws: DomainValidationError.self) { try scenario.evaluate(budgetDates: scenario.range(1, 31)) }
    }

    @Test func expenseModeRejectsCashFunding() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        scenario.mode = .expenseLimit
        #expect(throws: DomainValidationError.self) { try scenario.evaluate(budgetDates: scenario.range(1, 31)) }
    }

    @Test func validCashPeriodReportsZeroCarry() throws {
        var scenario = try BudgetCashFundingFixture()
        scenario.allocations = [try scenario.allocation("300")]
        let period = try scenario.evaluate(budgetDates: scenario.range(1, 31)).value?.first
        #expect(period?.carry?.value == .zero)
    }
}
