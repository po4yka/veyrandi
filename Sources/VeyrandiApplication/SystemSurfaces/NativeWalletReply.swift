public import VeyrandiCore

public enum NativeWalletReply {
    public static func left(after payment: Money, in budget: SystemSurfaceBudget) throws -> Money? {
        guard let remaining = budget.remaining, !remaining.isEstimated,
            remaining.money.currency == payment.currency
        else { return nil }
        return try remaining.money.subtracting(payment)
    }

    public static func allowance(
        after payment: Money, in budget: SystemSurfaceBudget, today: FinancialDate
    ) throws -> Money? {
        guard let left = try left(after: payment, in: budget),
            let allowance = try DailyAllowance.evaluate(
                capacity: MoneyCalculations.quantity(left), today: today, period: budget.period
            ).allowance
        else { return nil }
        return try MoneyCalculations.quantize(allowance, using: DecimalQuantization(scale: left.currency.minorUnits))
            .money
    }
}
