import Foundation
import Testing
import VeyrandiCore

/// The per-day spending of one budget period must agree with the period total of `BudgetEngine.evaluate`, because
/// the pace chart draws the first and the readout shows the second. The fixture period has 30 days from the
/// fixture day: day 0 is 1 October 2026 and the cutoff is the last day of the period.
struct BudgetDailySpendingTests {
    @Test func daysSumToThePeriodSpendingAndATransferIsNotSpending() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 29, limit: "400")
        let other = try scenario.addUnit()
        scenario.cutoffOffset = 29
        scenario.events = [
            try scenario.event(.expense, "48.30", day: 1),
            try scenario.event(.expense, "18.50", day: 2),
            try scenario.event(.refund, "5.00", outgoing: false, day: 2),
            try scenario.transfer("100.00", to: other, day: 3),
        ]
        let daily = try scenario.dailySpending(period)
        let days = try #require(daily.value)
        let first = scenario.fixture.day
        #expect(days[try first.adding(days: 1)]?.value == (try rational("48.30")))
        #expect(days[try first.adding(days: 2)]?.value == (try rational("13.50")))
        #expect(days[try first.adding(days: 3)] == nil)
        #expect(days.count == 2)
        #expect(daily.gaps.isEmpty)
        let total = try days.values.reduce(try rational("0")) { try $0.adding($1.value) }
        #expect(total == (try rational("61.80")))
        #expect(try scenario.evaluate().value?.first?.spending.value == total)
    }

    @Test func aRuleSelectsTheSameAmountsAsThePeriodResult() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        let other = try scenario.addUnit()
        scenario.cutoffOffset = 4
        scenario.events = [
            try scenario.event(.expense, "40", day: 1), try scenario.event(.expense, "25", unit: other, day: 2),
        ]
        var selection = BudgetCalculationSelection()
        let account = ScopedReference<Account>(spaceID: scenario.fixture.metadata.spaceID, id: other.account.id)
        selection.rules = [try scenario.rule(.init(accounts: [account]))]
        let days = try #require(scenario.dailySpending(period, selection: selection).value)
        #expect(days.count == 1)
        #expect(days[try scenario.fixture.day.adding(days: 2)]?.value == (try rational("25")))
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("25")))
    }

    @Test func aMissingRateIsTheSameGapAsThePeriodResultAndTheDayIsNotCounted() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.cutoffOffset = 4
        scenario.events = [
            try scenario.event(.expense, "100", unit: euro, day: 1), try scenario.event(.expense, "50", day: 2),
        ]
        let daily = try scenario.dailySpending(period)
        let evaluated = try scenario.evaluate()
        #expect(!daily.gaps.isEmpty)
        #expect(daily.gaps == evaluated.gaps)
        #expect(daily.gaps.contains { $0.hasPrefix("budget FX EUR period ") })
        let days = try #require(daily.value)
        #expect(days[try scenario.fixture.day.adding(days: 1)] == nil)
        #expect(days[try scenario.fixture.day.adding(days: 2)]?.value == (try rational("50")))
    }

    @Test func anEntryWithoutTheSelectedDateIsTheSameGapAsThePeriodResult() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        scenario.cutoffOffset = 4
        scenario.events = [try scenario.event(.expense, "40", day: 1)]
        var selection = BudgetCalculationSelection()
        selection.dateBasis = .bankBooking
        let daily = try scenario.dailySpending(period, selection: selection)
        let evaluated = try scenario.evaluate(selection: selection)
        #expect(daily.gaps.contains { $0.hasPrefix("budget missing date ") })
        #expect(daily.gaps == evaluated.gaps)
        #expect(daily.value?.isEmpty == true)
    }

    @Test func anInactiveBudgetHasNoValue() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        scenario.cutoffOffset = 4
        scenario.events = [try scenario.event(.expense, "40", day: 1)]
        let inactive = Budget(
            id: scenario.budget.id, metadata: try scenario.metadata(BudgetScenario.trashed),
            definition: scenario.budget.definition)
        let daily = try scenario.dailySpending(period, budget: inactive)
        #expect(daily.value == nil)
        #expect(daily.gaps == ["inactive budget"])
    }

    @Test func aPeriodWithoutFinancialEffectHasNoValueAndNamesThePeriod() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500", state: BudgetScenario.trashed)
        scenario.cutoffOffset = 4
        scenario.events = [try scenario.event(.expense, "40", day: 1)]
        let daily = try scenario.dailySpending(period)
        #expect(daily.value == nil)
        #expect(daily.gaps == ["inactive budget period"])
    }

    @Test func aStaleReadBasisIsRejected() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        scenario.cutoffOffset = 4
        scenario.events = [try scenario.event(.expense, "40", day: 1)]
        let basis = scenario.fixture.basis
        let other = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: UUID(),
            storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision)
        #expect(throws: DomainValidationError.self) { try scenario.dailySpending(period, current: other) }
    }

    @Test func spendingAfterTheCutoffIsAbsentAsInThePeriodTotal() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 9, limit: "500")
        scenario.cutoffOffset = 3
        scenario.events = [
            try scenario.event(.expense, "40", day: 1), try scenario.event(.expense, "10", day: 3),
            try scenario.event(.expense, "99", day: 5),
        ]
        let days = try #require(scenario.dailySpending(period).value)
        #expect(days.count == 2)
        #expect(days[try scenario.fixture.day.adding(days: 5)] == nil)
        let total = try days.values.reduce(try rational("0")) { try $0.adding($1.value) }
        #expect(total == (try rational("50")))
        #expect(try scenario.evaluate().value?.first?.spending.value == total)
    }

    /// 33.33 EUR at 1.0825 is 36.079725, 10.10 EUR is 10.93325, and 5 USD stays 5 (by hand). The exact days add up to
    /// the exact period spending, which no rounding to cents would give.
    @Test func convertedDaysAddUpExactlyToThePeriodSpending() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 4, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.cutoffOffset = 4
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.0825"),
            provenance: RateProvenance(source: "manual", date: scenario.fixture.day, manualOverride: true))
        scenario.rates = [rate]
        scenario.events = [
            try scenario.event(.expense, "33.33", unit: euro, day: 1),
            try scenario.event(.expense, "10.10", unit: euro, day: 2), try scenario.event(.expense, "5", day: 1),
        ]
        let daily = try scenario.dailySpending(period)
        let days = try #require(daily.value)
        #expect(daily.gaps.isEmpty)
        #expect(days[try scenario.fixture.day.adding(days: 1)]?.value == (try rational("41.079725")))
        #expect(days[try scenario.fixture.day.adding(days: 2)]?.value == (try rational("10.93325")))
        let total = try days.values.reduce(try rational("0")) { try $0.adding($1.value) }
        #expect(total == (try rational("52.012975")))
        #expect(try scenario.evaluate().value?.first?.spending.value == total)
    }

    @Test func aPeriodOutsideTheInputIsRejected() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 4, limit: "500")
        let stranger = try BudgetPeriod(
            metadata: scenario.fixture.metadata, budget: scenario.reference,
            definition: .init(
                dates: .init(start: scenario.fixture.day, end: scenario.fixture.day.adding(days: 4)),
                limit: Money("500", currency: .usd), rollover: BudgetRollover()))
        #expect(throws: DomainValidationError.self) { try scenario.dailySpending(stranger) }
    }
}

extension BudgetScenario {
    /// A same-currency transfer between the fixture unit and `unit`; it moves money and spends none.
    fileprivate func transfer(_ amount: String, to unit: AccountUnit, day: Int) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .transferPrincipal, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let outgoing = try AccountMovement(
            metadata: fixture.metadata, component: reference, unit: fixture.unit, amount: money.negated())
        let incoming = try AccountMovement(metadata: fixture.metadata, component: reference, unit: unit, amount: money)
        return try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: day), recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [outgoing, incoming]))
    }

    /// The per-day spending of `period` with the same ledger and context as `evaluate`.
    fileprivate func dailySpending(
        _ period: BudgetPeriod, selection: BudgetCalculationSelection = .init(), budget: Budget? = nil,
        current: CalculationReadBasis? = nil
    ) throws -> FinancialCalculationResult<[FinancialDate: ExactQuantity]> {
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account] + extraAccounts,
            units: [fixture.unit] + extraUnits, openings: [fixture.opening] + extraOpenings, events: events,
            catalog: catalog)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day.adding(days: cutoffOffset), reportingCurrency: .usd,
            rates: rates)
        return try BudgetEngine.dailySpending(
            .init(budget: budget ?? self.budget, periods: periods, ledger: ledger, selection: selection),
            period: period, context: context, current: current ?? fixture.basis)
    }
}
