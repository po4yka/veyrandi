import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetNewMonthTests {
    @Test func aNewBudgetStartsOnTheFirstDayOfTheMonthAndRunsTwelveWholeMonths() throws {
        let input = try NativeBudgetInput(spaceID: SpaceID(), monthOf: FinancialDate(year: 2026, month: 12, day: 17))

        #expect(input.anchor == (try FinancialDate(year: 2026, month: 12, day: 1)))
        #expect(input.horizonEnd == (try FinancialDate(year: 2027, month: 11, day: 30)))
        #expect(input.cycle == .months(1))
    }

    @Test func aNewBudgetOnALeapDayEndsOnTheLastDayOfTheTwelfthMonth() throws {
        let input = try NativeBudgetInput(spaceID: SpaceID(), monthOf: FinancialDate(year: 2028, month: 2, day: 29))

        #expect(input.anchor == (try FinancialDate(year: 2028, month: 2, day: 1)))
        #expect(input.horizonEnd == (try FinancialDate(year: 2029, month: 1, day: 31)))
    }

    @Test func spentInAMonthlyBudgetEqualsTheExpenseOfTheSameMonth() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "1500")
        let records = [
            try fixture.expense("40.10", 9, 2), try fixture.expense("55.90", 9, 20),
            try fixture.expense("12", 8, 31), try fixture.expense("7", 10, 1),
        ]
        let read = try fixture.read(plan, records)
        let today = try fixture.day(9, 24)
        let month = try FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 30))

        let pace = try NativeBudgetPace.make(plan: plan, period: fixture.period(plan, 9), read: read, today: today)
        let totals = try NativeTransactionTotals(records: records.filter { month.contains($0.dates.financialDate) })

        #expect(pace.spent?.money == totals.lines.first?.expense)
        #expect(pace.spent?.money == (try fixture.eur("96")))
    }
}
