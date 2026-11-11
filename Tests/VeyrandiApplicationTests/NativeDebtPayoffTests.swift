import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtPayoffTests {
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try .init(year: year, month: month, day: day)
    }
    private func rows(_ payoff: RetainedDebtPayoff) -> [String] {
        payoff.rows.map { "\($0.date.month)/\($0.date.day) \($0.total.amount.canonicalString)" }
    }

    @Test func theTimelineRepeatsTheMinimumMonthlyOnTheOpeningDay() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250")
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day)
        )
        #expect(timeline.clears)
        #expect(
            timeline.steps == [
                .init(date: try day(2026, 10, 24), amount: try scenario.eur("250")),
                .init(date: try day(2026, 11, 24), amount: try scenario.eur("250")),
                .init(date: try day(2026, 12, 24), amount: try scenario.eur("250")),
                .init(date: try day(2027, 1, 24), amount: try scenario.eur("250")),
            ])
    }

    @Test func theNextPaymentIsTheEarliestStepAndSumsDebtsDueThatDay() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try FinancialDateRange(start: day(2026, 10, 1), end: day(2026, 12, 31))
        let paused = try scenario.debt("Paused", principal: "500", minimum: "100", pause: pause)
        let loan = try scenario.debt("Loan", principal: "1000", minimum: "250")
        _ = try scenario.debt("No minimum", principal: "500")
        let plans = try [scenario.plan(paused), scenario.plan(loan)]
        let next = try NativeDebtPaymentTimeline.next(of: plans, read: scenario.read, cutoff: scenario.fixture.day)
        #expect(next == .init(date: try day(2026, 10, 24), amount: try scenario.eur("250")))

        let card = try scenario.debt("Card", principal: "300", minimum: "100")
        let both = try [scenario.plan(loan), scenario.plan(card)]
        let sum = try NativeDebtPaymentTimeline.next(of: both, read: scenario.read, cutoff: scenario.fixture.day)
        #expect(sum == .init(date: try day(2026, 10, 24), amount: try scenario.eur("350")))
        #expect(try NativeDebtPaymentTimeline.next(of: [], read: scenario.read, cutoff: scenario.fixture.day) == nil)
    }

    @Test func aPauseSkipsPaymentsAndNoMinimumHasNoTimeline() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try FinancialDateRange(start: day(2026, 11, 1), end: day(2026, 12, 31))
        let paused = try scenario.debt("Loan", principal: "500", minimum: "250", pause: pause)
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(
                scenario.plan(paused), read: scenario.read, cutoff: scenario.fixture.day))
        #expect(timeline.steps.map(\.date) == [try day(2026, 10, 24), try day(2027, 1, 24)])
        let none = try scenario.debt("Other", principal: "500")
        #expect(
            try NativeDebtPaymentTimeline.evaluate(
                scenario.plan(none), read: scenario.read, cutoff: scenario.fixture.day)
                == nil)
    }

    @Test func theTimelineSplitsExactInterestIntoTheLastPayment() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12", minimum: "400")
        let timeline = try #require(
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day)
        )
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
        #expect(rows(prepared.payoff).sorted() == expected.sorted())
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
            try NativeDebtPaymentTimeline.evaluate(scenario.plan(id), read: scenario.read, cutoff: scenario.fixture.day)
        )
        #expect(timeline.clears)
        #expect(!timeline.steps.map(\.date).contains(try day(2026, 11, 24)))
    }

    private func wholeHorizonPause() throws -> FinancialDateRange {
        try .init(start: day(2026, 9, 25), end: day(2027, 12, 31))
    }

    @Test func aDebtThatGrowsOutsideItsPauseIsRefusedBesideAPausedDebt() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt(
            "Paused", principal: "1000", rate: "0.12", minimum: "100", pause: wholeHorizonPause())
        _ = try scenario.debt("Large", principal: "20000", rate: "0.12", minimum: "100")
        #expect(throws: NativeDebtPayoffRefusal.balanceDoesNotDecrease) {
            try NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 3,
                    strategy: .avalanche),
                read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device,
                at: scenario.clock)
        }
    }

    @Test func aPausedDebtDoesNotRefuseAPlanThatReducesTheOthers() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt(
            "Paused", principal: "2000", rate: "0.24", minimum: "50", pause: wholeHorizonPause())
        let other = try scenario.debt("Other", principal: "12000", rate: "0.12", minimum: "50")
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("200"), start: day(2026, 10, 24), horizonMonths: 3,
                strategy: .avalanche),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(prepared.payoff.rows.allSatisfy { $0.debt.id == other })
        #expect(prepared.payoff.rows.count == 3)
    }

    @Test func swappingInputsBetweenDebtsMakesAPlanStale() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let first = try scenario.debt("First", principal: "100", minimum: "10")
        let second = try scenario.debt("Second", principal: "200", minimum: "20")
        try scenario.commit(
            NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: first, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12,
                    strategy: .snowball),
                read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device,
                at: scenario.clock
            ).command)
        let saved = try #require(try scenario.plan(first).payoff)
        func edit(_ id: EntityID<Debt>, principal: String, minimum: String) throws {
            var input = try NativeDebtInput(editing: scenario.plan(id))
            input.repayment = try .init(minimum: scenario.eur(minimum))
            try scenario.commit(
                NativeDebtPreparation.prepare(
                    input, principal: scenario.eur(principal), read: scenario.read,
                    deviceID: scenario.fixture.device, at: scenario.clock
                ).command)
        }
        try edit(first, principal: "200", minimum: "20")
        try edit(second, principal: "100", minimum: "10")
        #expect(try !NativeDebtPayoffPreparation.isCurrent(saved, read: scenario.read, cutoff: scenario.fixture.day))
    }

    @Test func theRemainingAmountRoundsOnceFromTheExactSum() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try wholeHorizonPause()
        // 50 + 50 * 0.036 * 31 / 360 = 50.155 for each debt, so the exact sum is 100.31.
        let id = try scenario.debt("First", principal: "50", rate: "0.036", minimum: "1", pause: pause)
        _ = try scenario.debt("Second", principal: "50", rate: "0.036", minimum: "1", pause: pause)
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("2"), start: scenario.fixture.day.adding(days: 31), horizonMonths: 1,
                strategy: .avalanche),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(prepared.payoff.remaining == (try scenario.eur("100.31")))
    }

    @Test func aDebtThatOpensAfterTheSaveMakesThePlanStaleOnItsOpeningDate() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let today = scenario.fixture.day
        let id = try scenario.debt("Loan", principal: "300", minimum: "100")
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12,
                strategy: .snowball),
            read: scenario.read, cutoff: today, deviceID: scenario.fixture.device, at: scenario.clock)
        _ = try scenario.debt("Later", principal: "500", opened: today.adding(days: 10))
        #expect(try NativeDebtPayoffPreparation.isCurrent(prepared.payoff, read: scenario.read, cutoff: today))
        #expect(
            try !NativeDebtPayoffPreparation.isCurrent(
                prepared.payoff, read: scenario.read, cutoff: today.adding(days: 10)))
    }

    @Test func interestCountsWhatIsPaidAndWhatStaysOwedAtTheEnd() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let paused = try scenario.debt(
            "Paused", principal: "1000", rate: "0.12", minimum: "400", pause: wholeHorizonPause())
        let idle = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: paused, budget: scenario.eur("400"), start: day(2026, 10, 24), horizonMonths: 3,
                strategy: .avalanche),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        // 1000 * 0.12 * 91 / 360 stays owed: no row pays it.
        #expect(idle.payoff.rows.isEmpty)
        #expect(idle.payoff.interest == (try scenario.eur("30.33")))
        #expect(idle.payoff.remaining == (try scenario.eur("1030.33")))

        var other = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try other.debt("Loan", principal: "1000", rate: "0.12", minimum: "400")
        let paid = try NativeDebtPayoffPreparation.prepare(
            .init(debt: id, budget: other.eur("400"), start: day(2026, 10, 24), horizonMonths: 6, strategy: .avalanche),
            read: other.read, cutoff: other.fixture.day, deviceID: other.fixture.device, at: other.clock)
        // 10.00 + 6.30 + 2.16 posted at the three payments.
        #expect(paid.payoff.interest == (try other.eur("18.46")))
    }

    @Test func thePlanSpanCountsCalendarMonthsAcrossAPause() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let pause = try FinancialDateRange(start: day(2026, 11, 1), end: day(2026, 12, 31))
        let id = try scenario.debt("Loan", principal: "300", minimum: "100", pause: pause)
        let prepared = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12,
                strategy: .snowball),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(
            prepared.payoff.rows.map(\.date) == [try day(2026, 10, 24), try day(2027, 1, 24), try day(2027, 2, 24)])
        #expect(prepared.payoff.spanMonths == 5)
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
        #expect(
            try scenario.position(id, on: scenario.fixture.day).principal
                == MoneyCalculations.quantity(scenario.eur("300")))
        #expect(try NativeDebtPayoffPreparation.isCurrent(saved, read: scenario.read, cutoff: scenario.fixture.day))
        _ = try scenario.repay(id, principal: "10")
        #expect(try scenario.plan(id).payoff == saved)
        #expect(try !NativeDebtPayoffPreparation.isCurrent(saved, read: scenario.read, cutoff: scenario.fixture.day))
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
                debt: id, budget: scenario.eur("100"), start: day(2026, 10, 24), horizonMonths: 12,
                strategy: .snowball),
            read: scenario.read, cutoff: scenario.fixture.day, deviceID: scenario.fixture.device, at: scenario.clock)
        #expect(prepared.otherCurrencyDebts == 1)
        #expect(prepared.payoff.rows.allSatisfy { $0.debt.id == id })
    }
}
