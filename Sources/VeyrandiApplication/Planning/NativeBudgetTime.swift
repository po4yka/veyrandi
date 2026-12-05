public import VeyrandiCore

public struct NativeBudgetTime: Hashable, Sendable {
    public let limit: ExactRational
    public let cumulative: [ExactRational]

    public var spent: ExactRational { cumulative.last ?? .zero }
    public var left: ExactRational? { NativeLifeTime.difference(limit, spent) }

    public func left(after index: Int) -> ExactRational? {
        guard cumulative.indices.contains(index) else { return nil }
        return NativeLifeTime.difference(limit, cumulative[index])
    }

    public init?(
        limit: ExactRational, currency: Currency, spending: [(day: FinancialDate, amount: ExactRational)],
        basis: FinancialDate, in lifeTime: NativeLifeTime
    ) {
        guard let hours = lifeTime.hours(limit, in: currency, on: basis) else { return nil }
        var total: ExactRational? = .zero
        var cumulative: [ExactRational] = []
        for entry in spending {
            total = NativeLifeTime.sum(total, lifeTime.hours(entry.amount, in: currency, on: entry.day))
            guard let total else { return nil }
            cumulative.append(total)
        }
        self.limit = hours
        self.cumulative = cumulative
    }
}

extension NativeBudgetPace {
    public func time(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeBudgetTime? {
        guard state == .ready, let limit else { return nil }
        return NativeBudgetTime(
            limit: limit.exact.value, currency: currency,
            spending: days.map { ($0.day, $0.spending.value) },
            basis: min(today, period.end), in: lifeTime)
    }
}
