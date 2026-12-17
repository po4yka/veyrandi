public import VeyrandiCore

public struct NativeBudgetBarShares: Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case within
        case over
        case incomplete
        case unavailable
    }

    public let status: Status
    public let fill: Double
    public let overflow: Double
    public let spent: NativeBudgetFigure?
    public let remaining: NativeBudgetFigure?
    public let overBy: NativeBudgetFigure?
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let color: CategoryColor?
    public let time: NativeBudgetTime?

    public var limitShare: Double { status == .over ? 1 / (1 + overflow) : 1 }

    public static func make(
        plan: BudgetPlan, calculation: BudgetPeriodCalculation?, catalog: LedgerCatalog, time: NativeBudgetTime? = nil
    ) -> NativeBudgetBarShares {
        let category = singleCategory(of: plan.rules)
        let color = category.flatMap { reference in catalog.categories.first { $0.id == reference.id }?.color }
        guard let calculation else { return .state(.unavailable, category: category, color: color) }
        guard calculation.isComplete, let capacity = calculation.capacity,
            let remaining = plan.budget.definition.mode == .cashAssignment
                ? NativeCashBudgetStanding.left(capacity, spent: calculation.spending) : calculation.remaining
        else {
            return .state(.incomplete, category: category, color: color)
        }
        do {
            let positive = capacity.value.isPositive
            let over = remaining.value.isNegative
            let follows =
                NativeLifeTime.follows(time?.left, remaining.value) != nil
                && NativeLifeTime.follows(time?.spent, calculation.spending.value) != nil
            let shown = follows ? time : nil
            let ratio = positive ? try shown.map { try $0.spent.divided(by: $0.limit) } ?? calculation.ratio : nil
            let converted = calculation.balanceUsesConversion
            let overBy = try over ? NativeBudgetFigure(remaining.negated(), converted: converted) : nil
            return NativeBudgetBarShares(
                status: over ? .over : .within, fill: try fillShare(ratio, over: over, positive: positive),
                overflow: try overflowShare(ratio, over: over, positive: positive),
                spent: calculation.spentFigure,
                remaining: over ? nil : NativeBudgetFigure(remaining, converted: converted),
                overBy: overBy, category: category, color: color, time: shown)
        } catch {
            return .state(.unavailable, category: category, color: color)
        }
    }

    public static func rows(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis] = [],
        lifeTime: NativeLifeTime? = nil
    ) -> [EntityID<Budget>: NativeBudgetBarShares] {
        var result: [EntityID<Budget>: NativeBudgetBarShares] = [:]
        for plan in read.ledger.planning.budgets
        where plan.budget.metadata.state.isActive {
            var calculations: [BudgetPeriodCalculation]?
            do {
                calculations = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates)
                    .calculation.value
            } catch {
                NativeFailureLog.record("budget bar evaluation", error)
            }
            let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
            let calculation = calculations?.first { $0.period == period?.id }
            let time: NativeBudgetTime? = calculation.flatMap { current in
                guard let lifeTime, plan.budget.definition.mode == .expenseLimit else { return nil }
                return NativeBudgetTime.periods(
                    in: lifeTime, plan: plan, calculations: [current], at: (read, today, rates))[
                        current.period]
            }
            result[plan.budget.id] = make(
                plan: plan, calculation: calculation, catalog: read.ledger.catalog, time: time)
        }
        return result
    }

    private static func state(
        _ status: Status, category: ScopedReference<VeyrandiCore.Category>?, color: CategoryColor?
    ) -> Self {
        NativeBudgetBarShares(
            status: status, fill: 0, overflow: 0, spent: nil, remaining: nil, overBy: nil, category: category,
            color: color, time: nil)
    }

    private static func fillShare(_ ratio: ExactRational?, over: Bool, positive: Bool) throws -> Double {
        guard positive, let ratio, !over, !ratio.isNegative else { return positive && over ? 1 : 0 }
        return try geometry(ratio)
    }

    private static func overflowShare(_ ratio: ExactRational?, over: Bool, positive: Bool) throws -> Double {
        guard over else { return 0 }
        guard positive, let ratio else { return .infinity }
        return try geometry(ratio.subtracting(.one))
    }

    private static func geometry(_ share: ExactRational) throws -> Double {
        let shown = try share.quantized(using: DecimalQuantization(scale: 6))
        return shown.value.doubleApproximation
    }

    private static func singleCategory(of rules: [BudgetRule]) -> ScopedReference<VeyrandiCore.Category>? {
        let inclusions = rules.filter { $0.metadata.state.hasFinancialEffect && !$0.selection.excluded }
        guard !inclusions.isEmpty, inclusions.allSatisfy({ !$0.selection.categories.isEmpty }) else { return nil }
        let categories = inclusions.reduce(into: Set<ScopedReference<VeyrandiCore.Category>>()) {
            $0.formUnion($1.selection.categories)
        }
        return categories.count == 1 ? categories.first : nil
    }
}
