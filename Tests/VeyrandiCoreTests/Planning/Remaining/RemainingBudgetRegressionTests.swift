import Testing
import VeyrandiCore

struct RemainingBudgetRegressionTests {
    @Test func anchoredMonthEndAndLeapYear() throws {
        let anchor = try FinancialDate(year: 2024, month: 1, day: 31)
        let window = try FinancialDateRange(start: anchor, end: FinancialDate(year: 2024, month: 4, day: 1))
        let periods = try BudgetPeriodEngine.periods(anchor: anchor, cycle: .months(1), within: window)
        #expect(periods.map(\.start.day) == [31, 29, 31])
        #expect(periods[0].end == (try FinancialDate(year: 2024, month: 2, day: 28)))
        #expect(periods[1].end == (try FinancialDate(year: 2024, month: 3, day: 30)))
    }
    @Test func cycleBoundsAndWeeklyPeriods() throws {
        let fixture = try FinancialEngineFixture()
        let range = try FinancialDateRange(start: fixture.day, end: fixture.day.adding(days: 20))
        let periods = try BudgetPeriodEngine.periods(anchor: fixture.day, cycle: .weeks(1), within: range)
        #expect(periods.count == 3)
        #expect(throws: DomainValidationError.self) {
            try BudgetPeriodEngine.periods(anchor: fixture.day, cycle: .days(0), within: range)
        }
        #expect(throws: DomainValidationError.self) {
            try BudgetPeriodEngine.periods(anchor: fixture.day, cycle: .years(Int.max), within: range)
        }
    }
    @Test func signedCarryAndClosedDivergence() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("120")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .usd))
        let reference = ScopedReference<Budget>(spaceID: fixture.metadata.spaceID, id: budget.id)
        let first = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("100", currency: .usd),
                rollover: BudgetRollover(mode: .signed, cap: Money("5", currency: .usd)),
                closedSnapshot: .init(spaceID: fixture.metadata.spaceID, id: EntityID())))
        let second = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day.adding(days: 1), end: fixture.day.adding(days: 1)),
                limit: Money("100", currency: .usd), rollover: BudgetRollover()))
        var retained = BudgetRetainedBasis()
        retained.closedBases[first.id] = MoneyCalculations.quantity(try Money("110", currency: .usd))
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [first, second], ledger: ledger, retained: retained),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.carry?.value == ExactRational(try ExactDecimal("-20")))
        #expect(result.value?.last?.capacity?.value == ExactRational(try ExactDecimal("80")))
        #expect(result.value?.first?.closedDivergence?.value == ExactRational(try ExactDecimal("10")))
        #expect(try result.value?.first?.reaches(ExactRational(ExactDecimal("1"))) == true)
    }
    @Test func explicitExclusionWinsAndRetainsReview() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .usd))
        let reference = ScopedReference<Budget>(spaceID: fixture.metadata.spaceID, id: budget.id)
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("150", currency: .usd),
                rollover: BudgetRollover()))
        var selection = BudgetCalculationSelection()
        selection.rules = try [false, true].map {
            try BudgetRule(
                metadata: fixture.metadata, budget: reference,
                priority: 1, selection: .init(excluded: $0))
        }
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, selection: selection),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.spending.value == .zero)
        #expect(result.gaps.contains { $0.hasPrefix("budget rule review") })
    }
}

extension RemainingBudgetRegressionTests {
    @Test func cashAssignmentUsesOutstandingWithoutSecondConsumption() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let part = try #require(event.components.first)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Envelope", definition: .init(purpose: .envelope))
        let targetRef = ScopedReference<FundingTarget>(spaceID: fixture.metadata.spaceID, id: target.id)
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: targetRef,
            assignment: .init(money: Money("300", currency: .usd)))
        let use = try FundingUse(
            metadata: fixture.metadata, allocation: .init(spaceID: fixture.metadata.spaceID, id: allocation.id),
            money: Money("100", currency: .usd), kind: .consumed(.init(spaceID: fixture.metadata.spaceID, id: part.id)))
        var records = FundingRecords()
        records.targets = [target]
        records.allocations = [allocation]
        records.uses = [use]
        let read = try fixture.read(ledger: ledger).fundingRead(
            cutoff: fixture.day, reportingCurrency: .usd, records: records)
        let funding = try FundingEngine.evaluate(read: read, currentReadBasis: fixture.basis)
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Envelope", mode: .cashAssignment, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), rollover: BudgetRollover()))
        var retained = BudgetRetainedBasis()
        retained.cashFunding[period.id] = try .init(target: targetRef, funding: funding)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, retained: retained),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.capacity?.value == ExactRational(try ExactDecimal("300")))
        #expect(result.value?.first?.remaining?.value == ExactRational(try ExactDecimal("200")))
    }
}

extension RemainingBudgetRegressionTests {
    @Test func distantDailyWindowSeeksWithoutConsumingOutputLimit() throws {
        let anchor = try FinancialDate(year: 2026, month: 1, day: 1)
        let day = try FinancialDate(year: 2400, month: 1, day: 1)
        let periods = try BudgetPeriodEngine.periods(
            anchor: anchor, cycle: .days(1),
            within: .init(start: day, end: day), maximum: 1)
        #expect(periods.count == 1)
        #expect(periods.first?.start == day)
    }
}
