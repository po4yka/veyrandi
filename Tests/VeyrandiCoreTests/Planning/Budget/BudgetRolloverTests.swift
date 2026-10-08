import Testing
import VeyrandiCore

struct BudgetRolloverTests {
    private func chain(mode: RolloverMode, cap: String?, spending: [String]) throws -> [BudgetPeriodCalculation] {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = spending.count - 1
        let rollover = try BudgetRollover(mode: mode, cap: cap.map { try Money($0, currency: .usd) })
        for (day, amount) in spending.enumerated() {
            try scenario.addPeriod(day, day, limit: "100", rollover: rollover)
            scenario.events.append(try scenario.fixture.expense(amount, on: scenario.fixture.day.adding(days: day)))
        }
        return try #require(try scenario.evaluate().value)
    }

    @Test(arguments: [RolloverMode.signed, .positiveOnly])
    func positiveCarryAboveTheCapIsCapped(mode: RolloverMode) throws {
        let periods = try chain(mode: mode, cap: "30", spending: ["50", "0.01"])
        #expect(periods[0].carry?.value == (try rational("30")))
        #expect(periods[1].capacity?.value == (try rational("130")))
    }

    @Test(arguments: [RolloverMode.signed, .positiveOnly])
    func positiveCarryBelowTheCapPasses(mode: RolloverMode) throws {
        let periods = try chain(mode: mode, cap: "30", spending: ["80", "0.01"])
        #expect(periods[0].carry?.value == (try rational("20")))
        #expect(periods[1].capacity?.value == (try rational("120")))
    }

    @Test func capAppliesAgainAlongAThreePeriodChain() throws {
        let periods = try chain(mode: .signed, cap: "30", spending: ["50", "120", "1"])
        #expect(periods[0].carry?.value == (try rational("30")))
        #expect(periods[1].capacity?.value == (try rational("130")))
        #expect(periods[1].carry?.value == (try rational("10")))
        #expect(periods[2].capacity?.value == (try rational("110")))
    }

    @Test func positiveOnlyDropsADeficitAndSignedKeepsIt() throws {
        let positiveOnly = try chain(mode: .positiveOnly, cap: "30", spending: ["130", "1"])
        #expect(positiveOnly[0].carry?.value == .zero)
        #expect(positiveOnly[1].capacity?.value == (try rational("100")))
        let signed = try chain(mode: .signed, cap: "30", spending: ["130", "1"])
        #expect(signed[0].carry?.value == (try rational("-30")))
        #expect(signed[1].capacity?.value == (try rational("70")))
    }

    private func provisional(_ gaps: [String]) -> Int { gaps.filter { $0.hasPrefix("budget carry provisional") }.count }

    @Test func carryFromAnUnfinishedPeriodIsProvisionalAndPassesOn() throws {
        var scenario = try BudgetScenario()
        let rollover = try BudgetRollover(mode: .signed)
        let first = try scenario.addPeriod(0, 2, limit: "100", rollover: rollover)
        let second = try scenario.addPeriod(3, 5, limit: "100", rollover: rollover)
        let third = try scenario.addPeriod(6, 8, limit: "100", rollover: rollover)
        scenario.events = [try scenario.fixture.expense("30")]
        let result = try scenario.evaluate()
        let periods = try #require(result.value)
        #expect(periods[1].capacity?.value == (try rational("170")))
        #expect(periods[2].capacity?.value == (try rational("270")))
        #expect(!result.gaps.contains { $0.hasSuffix("period \(first.id.rawValue)") && $0.hasPrefix("budget carry") })
        let intoSecond = "budget carry provisional from \(first.id.rawValue) period \(second.id.rawValue)"
        let intoThird = "budget carry provisional from \(second.id.rawValue) period \(third.id.rawValue)"
        #expect(result.gaps.contains(intoSecond))
        #expect(result.gaps.contains(intoThird))
        #expect(intoSecond != intoThird)
        #expect(provisional(result.gaps) == 2)
    }

    @Test func carryFromAnEndedPeriodIsFinal() throws {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = 1
        let rollover = try BudgetRollover(mode: .signed)
        try scenario.addPeriod(0, 0, limit: "100", rollover: rollover)
        try scenario.addPeriod(1, 1, limit: "100", rollover: rollover)
        scenario.events = [try scenario.fixture.expense("30")]
        let result = try scenario.evaluate()
        #expect(result.value?.last?.capacity?.value == (try rational("170")))
        #expect(provisional(result.gaps) == 0)
    }

    @Test func noRolloverFromAnUnfinishedPeriodIsNotProvisional() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 2, limit: "100")
        try scenario.addPeriod(3, 5, limit: "100")
        let result = try scenario.evaluate()
        #expect(result.value?.last?.capacity?.value == (try rational("100")))
        #expect(provisional(result.gaps) == 0)
    }
}
