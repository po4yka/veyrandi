public import VeyrandiCore

public struct NativeHoldingResult: Equatable, Sendable {
    public struct Part: Equatable, Sendable {
        public let paid: ExactQuantity?
        public let value: ExactQuantity?
        public let gain: ExactQuantity?
    }

    public let value: ExactQuantity?
    public let priceDay: FinancialDate?
    public let held: Part?
    public let sold: Part?
    public let income: [ExactQuantity]
    public let fees: ExactQuantity?
    public let total: ExactQuantity?
    public let percent: QuantizedDecimal?

    public var isHeldOnly: Bool { held != nil && sold == nil && income.isEmpty }
    public var mixesCurrencies: Bool {
        let amounts = [held, sold].flatMap { [$0?.paid, $0?.value] } + income
        return Set(amounts.compactMap { $0?.unit }).count > 1
    }

    public static func value(_ evaluation: InvestmentEvaluation?) -> Self? {
        guard let evaluation, let holding = evaluation.holding.value else { return nil }
        return Self(evaluation, holding: holding, history: evaluation.cost.value)
    }

    private init(_ evaluation: InvestmentEvaluation, holding: AssetHolding, history: CostBasisHistory?) {
        let share = ExactRational(holding.ownership)
        func owned(_ quantity: ExactQuantity?) -> ExactQuantity? {
            Self.known { try quantity?.scaled(by: share) }
        }
        value = evaluation.valuation?.value?.originalValue
        priceDay = value == nil ? nil : evaluation.valuation?.value?.quote?.basis.financialDate
        held =
            holding.quantity.isPositive
            ? Part(paid: owned(holding.currentBasis), value: value, gain: Self.known(evaluation.gain)) : nil
        let disposals = history.map { Array($0.realized.values) } ?? []
        sold =
            disposals.isEmpty
            ? nil
            : Part(
                paid: owned(Self.sum(disposals.map(\.disposedBasis))),
                value: owned(Self.sum(disposals.map(\.netProceeds))),
                gain: owned(Self.sum(disposals.map(\.realizedGain))))
        income = holding.distributions.reduce(into: []) { sums, distribution in
            if let index = sums.firstIndex(where: { $0.unit == distribution.value.unit }),
                let sum = Self.known({ [sums] in try sums[index].adding(distribution.value) })
            {
                sums[index] = sum
            } else {
                sums.append(distribution.value)
            }
        }
        let charged = history.map { history in
            history.records.trades.filter {
                $0.metadata.state.hasFinancialEffect && $0.terms.date <= history.asOf
                    && $0.terms.fees.amount.isPositive
            }
        }
        fees = owned(Self.sum((charged ?? []).map { MoneyCalculations.quantity($0.terms.fees) }))
        let parts = [held, sold].compactMap(\.self)
        let total = history == nil || parts.isEmpty ? nil : Self.sum(parts.map(\.gain) + income)
        self.total = total
        let paid = Self.sum(parts.map(\.paid))
        percent = total.flatMap { total in
            guard let paid, paid.unit == total.unit, !paid.value.isZero else { return nil }
            return total.value.dividedIfAvailable(by: paid.value)?.percentIfRepresentable(scale: 0)
        }
    }

    private static func sum(_ values: [ExactQuantity?]) -> ExactQuantity? {
        guard case let known = values.compactMap(\.self), known.count == values.count, let first = known.first,
            known.allSatisfy({ $0.unit == first.unit })
        else { return nil }
        return Self.known { try known.dropFirst().reduce(first) { try $0.adding($1) } }
    }

    private static func known(_ quantity: () throws -> ExactQuantity?) -> ExactQuantity? {
        do { return try quantity() } catch { return nil }
    }
}
