public struct DailyAllowanceResult: Hashable, Sendable {
    public let days: Int
    public let allowance: ExactQuantity?
    public let deficit: ExactQuantity
}

public enum DailyAllowance {
    /// The exact capacity for each day left in the period, today included, with a negative capacity as zero and its
    /// deficit apart. Before the period, all its days count; after it, there is no allowance. The caller rounds.
    public static func evaluate(
        capacity: ExactQuantity, today: FinancialDate, period: FinancialDateRange
    ) throws -> DailyAllowanceResult {
        let zero = ExactQuantity(value: .zero, unit: capacity.unit)
        let negative = capacity.value.isNegative
        let deficit = try negative ? ExactQuantity(value: capacity.value.negated(), unit: capacity.unit) : zero
        let start = max(today, period.start)
        guard start <= period.end else { return DailyAllowanceResult(days: 0, allowance: nil, deficit: deficit) }
        let days = start.days(to: period.end) + 1
        let available = negative ? zero : capacity
        let allowance = ExactQuantity(
            value: try available.value.divided(by: ExactRational(ExactDecimal(integer: Int64(days)))),
            unit: capacity.unit)
        return DailyAllowanceResult(days: days, allowance: allowance, deficit: deficit)
    }
}
