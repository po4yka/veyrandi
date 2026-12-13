import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetTimeTests {
    private let instant = Date(timeIntervalSince1970: 1_780_000_000)

    private func eur(_ value: String) throws -> Money { try Money(value, currency: .eur) }
    private func amount(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }
    private func march(_ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 3, day: day) }
    private func hours(_ value: ExactRational?) -> ExactDecimal? { NativeLifeTimeValue.shown(value)?.number }

    private func spending(
        _ entries: [(day: FinancialDate, amount: String)]
    ) throws -> (days: [FinancialDate], parts: [NativeLifeTimePart]) {
        let parts = try entries.map {
            NativeLifeTimePart(kind: .expense, amount: try amount($0.amount), currency: .eur, date: $0.day)
        }
        return (entries.map(\.day), parts)
    }

    private func raisedJob() throws -> NativeJob {
        let low = try PayDefinition(basis: .hourly(eur("16")), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(eur("20")), adjustments: PayAdjustments())
        return NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                NativeJobTerms(starts: try march(15), definition: high),
            ], createdAt: instant)
    }

    @Test("Budget in the life-time unit")
    func budgetInTime() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        let spent = try spending([(march(3), "480")])
        let budget = try #require(
            NativeBudgetTime(
                limit: amount("1200"), currency: .eur, days: spent.days, parts: spent.parts, basis: try march(20),
                in: time))
        #expect(NativeLifeTimeValue.shown(budget.limit)?.unit == .days)
        #expect(try hours(budget.limit) == ExactDecimal("2.5"))
        #expect(try hours(budget.spent) == ExactDecimal("24"))
        #expect(try hours(budget.left) == ExactDecimal("36"))
    }

    @Test("Pay change inside a budget period")
    func payChange() throws {
        let job = try raisedJob()
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let spent = try spending([(march(5), "320"), (march(18), "200")])
        let budget = try #require(
            NativeBudgetTime(
                limit: amount("1200"), currency: .eur, days: spent.days, parts: spent.parts, basis: try march(20),
                in: time))
        #expect(try hours(budget.limit) == ExactDecimal("2.5"))
        #expect(try hours(budget.spent) == ExactDecimal("30"))
        #expect(try hours(budget.left) == ExactDecimal("30"))
        let half = ExactRational(try ExactDecimal("0.5"))
        #expect(try budget.spent.divided(by: budget.limit).compared(to: half) == .orderedSame)
    }

    @Test("Spending over the limit leaves a negative time after each day over it")
    func over() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        let spent = try spending([(march(1), "300"), (march(2), "200")])
        let budget = try #require(
            NativeBudgetTime(
                limit: amount("400"), currency: .eur, days: spent.days, parts: spent.parts, basis: try march(2),
                in: time))
        #expect(try hours(budget.left) == ExactDecimal("-5"))
        #expect(try hours(budget.left(after: 0)) == ExactDecimal("5"))
        #expect(try hours(budget.left(after: 1)) == ExactDecimal("-5"))
        #expect(budget.left(after: 2) == nil)
    }

    @Test("Figure with no equivalent in a block")
    func noEquivalent() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        #expect(
            NativeBudgetTime(
                limit: try amount("1200"), currency: .usd, days: [], parts: [], basis: try march(2), in: time) == nil)
    }
}

struct NativeBudgetPeriodTimeTests {
    @Test("Each budget period gives its spending and left in time, as the pace of that period does")
    func periods() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(
            plan, [try fixture.expense("100.00", 9, 4), try fixture.expense("60.00", 10, 2)])
        let today = try fixture.day(10, 24)
        let time = try #require(
            NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: nil))
        let calculations = try #require(
            try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: []).calculation.value)
        let times = NativeBudgetTime.periods(
            in: time, plan: plan, calculations: calculations, at: (read, today, []))
        let october = try fixture.period(plan, 10)
        let pace = try NativeBudgetPace.make(plan: plan, period: october, read: read, today: today)
        let paced = try #require(pace.time(in: time, today: today))
        let octoberTime = try #require(times[october.id])
        #expect(octoberTime.spent == paced.spent)
        #expect(octoberTime.left == paced.left)
        let september = try #require(times[try fixture.period(plan, 9).id])
        #expect(september.spent == ExactRational(try ExactDecimal("5")))
        #expect(september.left == ExactRational(try ExactDecimal("15")))
    }
}
