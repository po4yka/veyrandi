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
}
