import Testing
import VeyrandiCore

struct BudgetGapTests {
    @Test func gapsBelongToTheirOwnPeriod() throws {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = 5
        let first = try scenario.addPeriod(0, 0, limit: "500")
        let second = try scenario.addPeriod(1, 1, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.events = [
            try scenario.event(.expense, "100", unit: euro, day: 0),
            try scenario.event(.expense, "30", unit: euro, day: 0),
            try scenario.event(.expense, "20", day: 1),
        ]
        let result = try scenario.evaluate()
        let rows = try #require(result.value)
        let firstRow = try #require(rows.first { $0.period == first.id })
        let secondRow = try #require(rows.first { $0.period == second.id })
        let expected = "budget FX EUR period \(first.id.rawValue)"
        #expect(firstRow.gaps == [expected])
        #expect(!firstRow.isComplete)
        #expect(secondRow.gaps.isEmpty)
        #expect(secondRow.isComplete)
        #expect(secondRow.spending.value == (try rational("20")))
        #expect(result.gaps == [expected])
    }

    @Test func resultGapsAreTheUnionOfPeriodGaps() throws {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = 5
        try scenario.addPeriod(0, 0, limit: "500")
        try scenario.addPeriod(1, 1, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.events = [
            try scenario.event(.expense, "100", unit: euro, day: 0),
            try scenario.event(.expense, "30", unit: euro, day: 1),
        ]
        let result = try scenario.evaluate()
        let rows = try #require(result.value)
        #expect(rows.allSatisfy { !$0.isComplete })
        #expect(Set(result.gaps) == Set(rows.flatMap(\.gaps)))
        #expect(result.gaps.count == 2)
    }
}
