import CostOfLifeCore
import Testing

struct DailyAllowanceTests {
    @Test func deficitAndExpiredPeriodRemainSeparateFromZeroAllowance() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let period = try FinancialDateRange(start: today, end: today.adding(days: 2))
        let negative = try DailyAllowance.evaluate(capacity: Money("-20", currency: .usd), today: today, period: period)
        #expect(negative.days == 3)
        #expect(negative.allowance?.value == .zero)
        #expect(negative.deficit == (try Money("20", currency: .usd)))
        let expired = try DailyAllowance.evaluate(
            capacity: Money("100", currency: .usd), today: today.adding(days: 3), period: period)
        #expect(expired.days == 0)
        #expect(expired.allowance == nil)
        #expect(expired.deficit.isZero)
        let before = try DailyAllowance.evaluate(
            capacity: Money("100", currency: .usd), today: today.adding(days: -1), period: period)
        #expect(before.days == 3)
    }

    @Test func remainingDaysIncludeTodayAndKeepRepeatingFractionExact() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let period = try FinancialDateRange(start: today, end: today.adding(days: 2))
        let result = try DailyAllowance.evaluate(capacity: Money("100", currency: .usd), today: today, period: period)
        #expect(result.days == 3)
        #expect(result.allowance?.value.canonicalNumerator == "100")
        #expect(result.allowance?.value.canonicalDenominator == "3")
        #expect(result.allowance?.unit == .money(.usd))
    }
}
