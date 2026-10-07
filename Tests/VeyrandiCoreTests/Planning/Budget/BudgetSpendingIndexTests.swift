import Testing
import VeyrandiCore

struct BudgetSpendingIndexTests {
    /// 366 daily periods and 2000 events must give the same per-period spending as a plain sum by day.
    @Test func spendingPerDailyPeriodMatchesAnIndependentSum() throws {
        var scenario = try BudgetScenario()
        scenario.cutoffOffset = 400
        var expected: [Int: Int] = [:]
        for day in 0...365 { try scenario.addPeriod(day, day, limit: "1000") }
        for index in 0..<2000 {
            let day = (index * 7) % 366
            let amount = index % 13 + 1
            expected[day, default: 0] += amount
            scenario.events.append(try scenario.event(.expense, String(amount), day: day))
        }
        let result = try scenario.evaluate()
        let rows = try #require(result.value)
        #expect(rows.count == 366)
        #expect(result.gaps.isEmpty)
        for (day, row) in rows.enumerated() {
            #expect(row.spending.value == (try rational(String(expected[day, default: 0]))))
        }
    }
}
