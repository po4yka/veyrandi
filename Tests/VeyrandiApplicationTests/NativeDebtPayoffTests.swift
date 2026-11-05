import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtPayoffTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try .init(year: year, month: month, day: day)
    }
    private func rows(_ payoff: RetainedDebtPayoff) throws -> [String] {
        try payoff.rows.map { "\($0.date.month)/\($0.date.day) \($0.total.amount.canonicalString)" }
    }

    @Test func theTimelineRepeatsTheMinimumMonthlyOnTheOpeningDay() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250")
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day))
        #expect(timeline.clears)
        #expect(
            timeline.steps == [
                .init(date: try day(2026, 10, 24), amount: try scenario.eur("250")),
                .init(date: try day(2026, 11, 24), amount: try scenario.eur("250")),
                .init(date: try day(2026, 12, 24), amount: try scenario.eur("250")),
                .init(date: try day(2027, 1, 24), amount: try scenario.eur("250")),
            ])
    }

    @Test func aPauseSkipsPaymentsAndNoMinimumHasNoTimeline() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try FinancialDateRange(start: day(2026, 11, 1), end: day(2026, 12, 31))
        let paused = try scenario.debt("Loan", principal: "500", minimum: "250", pause: pause)
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(paused), read: scenario.read, cutoff: scenario.fixture.day))
        #expect(timeline.steps.map(\.date) == [try day(2026, 10, 24), try day(2027, 1, 24)])
        let none = try scenario.debt("Other", principal: "500")
        #expect(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(none), read: scenario.read, cutoff: scenario.fixture.day)
                == nil)
    }

    @Test func theTimelineSplitsExactInterestIntoTheLastPayment() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12", minimum: "400")
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day))
        #expect(timeline.clears)
        // Each payment posts interest in whole cents: 10.00, then 6.30 on 610, then 2.16 on 216.30.
        let expected = try ["400", "400", "218.46"].map { try scenario.eur($0) }
        let amounts = timeline.steps.map(\.amount)
        #expect(amounts == expected)
    }

    @Test(arguments: [
        (RetainedDebtPayoffStrategy.snowball, ["10/24 100", "10/24 100", "11/24 100", "11/24 100", "12/24 100"]),
        (RetainedDebtPayoffStrategy.priority, ["10/24 150", "10/24 50", "11/24 150", "11/24 50", "12/24 100"]),
    ])
    func theStrategiesPreserveMinimumsAndOrderTheExtraPayment(
        strategy: RetainedDebtPayoffStrategy, expected: [String]
    ) throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let large = try scenario.debt("Large", principal: "300", minimum: "100", priority: 1)
        _ = try scenario.debt("Small", principal: "200", minimum: "50", priority: 2)
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: large, budget: scenario.eur("200"), start: day(2026, 10, 24), horizonMonths: 12,
                strategy: strategy),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(prepared.payoff.completed)
        #expect(try rows(prepared.payoff).sorted() == expected.sorted())
        #expect(prepared.payoff.remaining.isZero)
    }

    @Test func avalanchePaysTheHighestRateFirst() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let low = try scenario.debt("Low", principal: "100", minimum: "10")
        let high = try scenario.debt("High", principal: "1000", rate: "0.24", minimum: "10")
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: low, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 1,
                strategy: .avalanche),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(!prepared.payoff.completed)
        let first = prepared.payoff.rows.first { $0.debt.id == high }
        #expect(first?.total == (try scenario.eur("90")))
        #expect(first?.interest == (try scenario.eur("20")))
    }

    @Test func accrualDuringAPauseIsNotAFailedPayment() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try FinancialDateRange(start: day(2026, 11, 1), end: day(2026, 11, 30))
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12", minimum: "400", pause: pause)
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day))
        #expect(timeline.clears)
        #expect(!timeline.steps.map(\.date).contains(try day(2026, 11, 24)))
    }

    @Test func refusalsNameTheirCause() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.24", minimum: "5")
        func attempt(budget: String, start: FinancialDate) throws {
            _ = try NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: id, budget: scenario.eur(budget), start: start, horizonMonths: 12, strategy: .avalanche),
                read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device,
                at: scenario.clock)
        }
        #expect(throws: NativeDebtPayoffRefusal.startNotAfterToday) {
            try attempt(budget: "100", start: scenario.fixture.day)
        }
        #expect(throws: NativeDebtPayoffRefusal.budgetBelowMinimums) {
            try attempt(budget: "4", start: day(2026, 10, 24))
        }
        #expect(throws: NativeDebtPayoffRefusal.balanceDoesNotDecrease) {
            try attempt(budget: "6", start: day(2026, 10, 24))
        }
    }

    @Test func aSavedPlanKeepsBalancesAndShowsChangedSources() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "300", minimum: "100")
        let events = scenario.book.events
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12,
                strategy: .snowball),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        try scenario.commit(prepared.command)
        let saved = try #require(try scenario.plan(id).payoff)
        #expect(saved == prepared.payoff)
        #expect(scenario.book.events == events)
        #expect(try scenario.position(id, on: scenario.fixture.day).principal
            == MoneyCalculations.quantity(scenario.eur("300")))
        #expect(try NativeDebtPayoffPreparation.isCurrent(saved, read: scenario.read))
        _ = try scenario.repay(id, principal: "10")
        #expect(try scenario.plan(id).payoff == saved)
        #expect(try !NativeDebtPayoffPreparation.isCurrent(saved, read: scenario.read))
    }

    @Test func otherCurrencyDebtsStayOutAndAreCounted() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "300", minimum: "100")
        var other = NativeDebtInput(spaceID: scenario.fixture.space, opened: scenario.fixture.day)
        other.name = "Dollars"; other.currency = .usd; other.direction = .owed
        other.policy = .init(accrual: .interestFree)
        try scenario.commit(
            NativeDebtPreparation.prepare(
                other, principal: Money("50", currency: .usd), read: scenario.read,
                deviceID: scenario.fixture.device, at: scenario.clock
            ).command)
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12, strategy: .snowball),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(prepared.otherCurrencyDebts == 1)
        #expect(prepared.payoff.rows.allSatisfy { $0.debt.id == id })
    }
}
