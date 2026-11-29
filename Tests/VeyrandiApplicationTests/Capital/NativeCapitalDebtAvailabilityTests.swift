import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeCapitalDebtAvailabilityTests {
    @Test func percentFractionOfAWideValueIsStillAvailable() throws {
        let wide = try ExactDecimal("9999999999999999999999999999999999.9999")
        #expect(NativePercentFraction.value(percent: wide) != nil)
    }

    @Test func debtPositionMatchesTheEngineAndIsNilBeforeTheDebtOpens() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250")
        let plan = try scenario.plan(id)
        let read = try scenario.read
        let day = scenario.fixture.day
        let position = try #require(NativeDebtPositionRead.value(for: plan, read: read, cutoff: day))
        #expect(position == (try scenario.position(id, on: day)))
        let before = try day.adding(days: -400)
        #expect(NativeDebtPositionRead.value(for: plan, read: read, cutoff: before) == nil)
    }

    @Test func paymentTimelineAndFirstMonthlyDateAreNilWhenTheDatesRunOut() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250")
        let plan = try scenario.plan(id)
        let read = try scenario.read
        let day = scenario.fixture.day
        let timeline = try #require(NativeDebtPaymentTimeline.value(plan, read: read, cutoff: day))
        #expect(timeline == (try NativeDebtPaymentTimeline.evaluate(plan, read: read, cutoff: day)))
        let first = try #require(NativeDebtPayoffDates.firstMonthly(onDayOf: day, after: day))
        #expect(first == (try NativeDebtPayoffDates.monthly(onDayOf: day, after: day, count: 1).first))
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(NativeDebtPayoffDates.firstMonthly(onDayOf: day, after: last) == nil)
    }

    @Test func debtInputOpensForAnActiveDebtAndIsNilForAnInactiveOne() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000")
        let plan = try scenario.plan(id)
        let input = try #require(NativeDebtInput.value(editing: plan))
        #expect(input.debtID == id)
        let debt = try Debt(
            metadata: .init(spaceID: scenario.fixture.space, createdAt: scenario.fixture.instant, state: .archived),
            definition: .init(name: "Closed loan", direction: .owed, principal: Money("100", currency: .eur)))
        let closed = try DebtPlan(debt: debt, opened: scenario.fixture.day, policy: .init(accrual: .interestFree))
        #expect(NativeDebtInput.value(editing: closed) == nil)
    }

    @Test func settlementTotalAddsPrincipalInterestAndFees() throws {
        let amounts = try DebtSettlementAmounts(
            principal: Money("100", currency: .eur), interest: Money("5", currency: .eur),
            fees: Money("1.50", currency: .eur))
        #expect(amounts.total == (try Money("106.50", currency: .eur)))
    }

    private func row(_ total: Money, _ zero: Money) throws -> RetainedDebtPayoffRow {
        try RetainedDebtPayoffRow(
            date: FinancialDate(year: 2026, month: 10, day: 1), debt: .init(spaceID: SpaceID(), id: .init()),
            principal: zero, interest: zero, fees: zero, total: total)
    }

    private func payoff(_ rows: [RetainedDebtPayoffRow]) throws -> RetainedDebtPayoff {
        try RetainedDebtPayoff(
            strategy: .avalanche, budget: Money("100", currency: .eur),
            start: FinancialDate(year: 2026, month: 10, day: 1),
            horizonMonths: 12, rows: rows, remaining: Money("0", currency: .eur), interest: Money("0", currency: .eur),
            completed: true, sourceDigest: "digest")
    }

    @Test func totalPaidSumsTheRowsAndIsNilWhenTheSumOverflows() throws {
        let eur = try Money("0", currency: .eur)
        let rows = try [row(Money("40", currency: .eur), eur), row(Money("60", currency: .eur), eur)]
        #expect(try payoff(rows).totalPaid == (try Money("100", currency: .eur)))
        let huge = try Money(String(repeating: "9", count: 38), currency: .eur)
        let overflow = try [row(huge, eur), row(huge, eur)]
        #expect(try payoff(overflow).totalPaid == nil)
    }
}
