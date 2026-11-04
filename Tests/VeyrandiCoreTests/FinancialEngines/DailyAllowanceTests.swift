import Testing
import VeyrandiCore

struct DailyAllowanceTests {
    private func dollars(_ amount: String) throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money(amount, currency: .usd))
    }

    @Test func anExactCapacityDividesWithoutAnEarlierRounding() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let period = try FinancialDateRange(start: today, end: today.adding(days: 1))
        // 16.87 − 9.204 = 7.666, and 7.666 ÷ 2 = 3.833.
        let capacity = try dollars("16.87").subtracting(dollars("9.204"))
        let result = try DailyAllowance.evaluate(capacity: capacity, today: today, period: period)
        #expect(result.days == 2)
        #expect(result.allowance == (try dollars("3.833")))
    }

    @Test func deficitAndExpiredPeriodRemainSeparateFromZeroAllowance() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let period = try FinancialDateRange(start: today, end: today.adding(days: 2))
        let negative = try DailyAllowance.evaluate(capacity: dollars("-20"), today: today, period: period)
        #expect(negative.days == 3)
        #expect(negative.allowance?.value == .zero)
        #expect(negative.deficit == (try dollars("20")))
        let expired = try DailyAllowance.evaluate(
            capacity: dollars("100"), today: today.adding(days: 3), period: period)
        #expect(expired.days == 0)
        #expect(expired.allowance == nil)
        #expect(expired.deficit.value == .zero)
        let before = try DailyAllowance.evaluate(
            capacity: dollars("100"), today: today.adding(days: -1), period: period)
        #expect(before.days == 3)
    }

    @Test func remainingDaysIncludeTodayAndKeepRepeatingFractionExact() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let period = try FinancialDateRange(start: today, end: today.adding(days: 2))
        let result = try DailyAllowance.evaluate(capacity: dollars("100"), today: today, period: period)
        #expect(result.days == 3)
        #expect(result.allowance?.value.canonicalNumerator == "100")
        #expect(result.allowance?.value.canonicalDenominator == "3")
        #expect(result.allowance?.unit == .money(.usd))
    }
}
