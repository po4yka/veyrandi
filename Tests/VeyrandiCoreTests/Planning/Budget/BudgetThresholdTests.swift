import Testing
import VeyrandiCore

struct BudgetThresholdTests {
    private func second(
        limit: String, firstSpending: String = "250", secondSpending: String?
    ) throws -> BudgetPeriodCalculation {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = 1
        let rollover = try BudgetRollover(mode: .signed)
        try scenario.addPeriod(0, 0, limit: "100", rollover: rollover)
        try scenario.addPeriod(1, 1, limit: limit, rollover: rollover)
        scenario.events = [try scenario.fixture.expense(firstSpending)]
        if let secondSpending {
            scenario.events.append(
                try scenario.fixture.expense(secondSpending, on: scenario.fixture.day.adding(days: 1)))
        }
        return try #require(try scenario.evaluate().value?.last)
    }

    @Test func overspentBudgetWithPositiveLimitAndNegativeEffectiveCapacityReachesAnyThreshold() throws {
        let period = try second(limit: "100", secondSpending: "30")
        #expect(period.capacity?.value == (try rational("-50")))
        #expect(period.ratio == nil)
        #expect(period.capacityExhausted)
        #expect(try period.reaches(rational("1")) == true)
    }

    @Test func zeroStatedLimitHasNoThresholdState() throws {
        let period = try second(limit: "0", secondSpending: "30")
        #expect(period.ratio == nil)
        #expect(!period.capacityExhausted)
        #expect(try period.reaches(rational("1")) == nil)
    }

    @Test func zeroStatedLimitWithPositiveCarryHasNoThresholdState() throws {
        let period = try second(limit: "0", firstSpending: "20", secondSpending: "30")
        #expect(period.capacity?.value == (try rational("80")))
        #expect(period.remaining?.value == (try rational("50")))
        #expect(period.ratio == nil)
        #expect(!period.capacityExhausted)
        #expect(try period.reaches(rational("0.25")) == nil)
    }

    @Test func exhaustedCapacityWithoutSpendingHasNoThresholdState() throws {
        let period = try second(limit: "100", secondSpending: nil)
        #expect(period.ratio == nil)
        #expect(!period.capacityExhausted)
        #expect(try period.reaches(rational("1")) == nil)
    }
}
