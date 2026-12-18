public import VeyrandiCore

public struct NativeCashBudgetStanding: Hashable, Sendable {
    public enum Figure: Hashable, Sendable {
        case left(ExactQuantity)
        case over(ExactQuantity)
    }

    public struct OtherCurrency: Hashable, Sendable {
        public let money: Money
        public let counted: ExactQuantity?
        public let rate: ExchangeRateBasis?
    }

    public let period: BudgetPeriod?
    public let setAside: ExactQuantity?
    public let spent: ExactQuantity?
    public let figure: Figure?
    public let missingRates: [Currency]
    public let isConverted: Bool
    public let otherCurrencies: [OtherCurrency]

    public init(
        plan: BudgetPlan, results: [BudgetPeriodCalculation]?, today: FinancialDate, funding: FundingRun? = nil
    ) {
        let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
        let result = period.flatMap { period in results?.first { $0.period == period.id } }
        var rates = result?.gapCauses.missingRates ?? []
        for case .conversion(let pair) in funding?.gaps ?? [] { rates.insert(pair.source) }
        self.period = period
        otherCurrencies = Self.otherCurrencies(in: funding)
        missingRates = rates.sorted { $0.code < $1.code }
        guard let result, result.isComplete, let capacity = result.capacity else {
            setAside = nil; spent = nil; figure = nil; isConverted = false
            return
        }
        setAside = capacity; spent = result.spending; isConverted = result.balanceUsesConversion
        figure = Self.figure(setAside: capacity, spent: result.spending)
    }

    public static func figure(setAside: ExactQuantity, spent: ExactQuantity) -> Figure? {
        if let left = left(setAside, spent: spent), !left.value.isNegative { return .left(left) }
        return left(spent, spent: setAside).map(Figure.over)
    }

    static func left(_ setAside: ExactQuantity, spent: ExactQuantity) -> ExactQuantity? {
        do {
            return try setAside.subtracting(spent)
        } catch {
            NativeFailureLog.record("cash budget left", error)
            return nil
        }
    }

    public static func otherCurrencies(in run: FundingRun?) -> [OtherCurrency] {
        guard let run else { return [] }
        let reporting = run.read.reportingCurrency
        do {
            var counted: [Currency: (money: Money, value: ExactRational)] = [:]
            for backing in run.backing where backing.balance.currency != reporting {
                let total = counted[backing.balance.currency]
                counted[backing.balance.currency] = (
                    try total.map { try $0.money.adding(backing.balance) } ?? backing.balance,
                    try total.map { try $0.value.adding(backing.reportingAmount) } ?? backing.reportingAmount
                )
            }
            var rows: [OtherCurrency] = try counted.compactMap { currency, total in
                let pair = CurrencyPair(source: currency, destination: reporting)
                guard !run.gaps.contains(.conversion(pair)),
                    let rate = try ExchangeSelection.select(
                        pair: pair, asOf: run.read.cutoff, rates: run.read.records.rates)
                else { return nil }
                return OtherCurrency(
                    money: total.money, counted: ExactQuantity(value: total.value, unit: .money(reporting)),
                    rate: rate.observation)
            }
            let excluded = Set(run.excludedUnits)
            for case .conversion(let pair) in run.gaps {
                let total = try run.read.records.units.filter { $0.currency == pair.source }
                    .reduce(Money(.zero, currency: pair.source)) { total, unit in
                        let reference = ScopedReference(spaceID: run.read.basis.spaceID, id: unit.id)
                        guard !excluded.contains(reference),
                            case .anchored(let balance) = run.read.records.balances[reference]
                        else { return total }
                        return try total.adding(balance)
                    }
                rows.append(OtherCurrency(money: total, counted: nil, rate: nil))
            }
            return rows.sorted { $0.money.currency.code < $1.money.currency.code }
        } catch {
            NativeFailureLog.record("cash budget other currencies", error)
            return []
        }
    }
}
