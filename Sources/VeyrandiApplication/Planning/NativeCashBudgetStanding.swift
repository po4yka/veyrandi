public import VeyrandiCore

public struct NativeCashBudgetStanding: Hashable, Sendable {
    public enum Figure: Hashable, Sendable {
        case left(ExactQuantity)
        case over(ExactQuantity)
    }

    public let period: BudgetPeriod?
    public let setAside: ExactQuantity?
    public let spent: ExactQuantity?
    public let figure: Figure?
    public let missingRates: [Currency]
    public let isConverted: Bool

    public init(
        plan: BudgetPlan, results: [BudgetPeriodCalculation]?, today: FinancialDate, funding: FundingRun? = nil
    ) {
        let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
        let result = period.flatMap { period in results?.first { $0.period == period.id } }
        var rates = result?.gapCauses.missingRates ?? []
        for case .conversion(let pair) in funding?.gaps ?? [] { rates.insert(pair.source) }
        self.period = period
        missingRates = rates.sorted { $0.code < $1.code }
        guard let result, result.isComplete, let capacity = result.capacity else {
            setAside = nil; spent = nil; figure = nil; isConverted = false
            return
        }
        setAside = capacity; spent = result.spending; isConverted = result.balanceUsesConversion
        if let left = Self.left(capacity, spent: result.spending), !left.value.isNegative {
            figure = .left(left)
        } else {
            figure = Self.left(result.spending, spent: capacity).map(Figure.over)
        }
    }

    static func left(_ setAside: ExactQuantity, spent: ExactQuantity) -> ExactQuantity? {
        do {
            return try setAside.subtracting(spent)
        } catch {
            NativeFailureLog.record("cash budget left", error)
            return nil
        }
    }
}
