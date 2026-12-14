import Foundation
public import VeyrandiCore

public struct NativeBudgetEnvelopeInput: Hashable, Sendable {
    public let ruleID: EntityID<BudgetRule>
    public let categoryID: EntityID<VeyrandiCore.Category>
    public let newCategoryName: String?
    public init(
        ruleID: EntityID<BudgetRule> = .init(), categoryID: EntityID<VeyrandiCore.Category>,
        newCategoryName: String? = nil
    ) {
        self.ruleID = ruleID; self.categoryID = categoryID; self.newCategoryName = newCategoryName
    }
}

public enum NativeBudgetEnvelopeCategories {
    public struct Option: Hashable, Sendable {
        public let id: EntityID<VeyrandiCore.Category>
        public let name: String
    }

    public static func available(
        read: FinancialEngineRead, excluding: Set<EntityID<VeyrandiCore.Category>>
    ) -> [Option] {
        let categories = read.ledger.catalog.categories
        let lookup = Dictionary(categories.map { ($0.id, $0) }) { first, _ in first }
        var related = excluding
        for id in excluding { related.formUnion(VeyrandiCore.Category.ancestors(of: id, in: lookup)) }
        return categories.filter {
            $0.metadata.state.isActive && ($0.applicability == .expense || $0.applicability == .both)
                && !related.contains($0.id)
                && !VeyrandiCore.Category.ancestors(of: $0.id, in: lookup).contains(where: excluding.contains)
        }
        .sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame
                ? $0.id.rawValue.uuidString < $1.id.rawValue.uuidString : order == .orderedAscending
        }
        .map { Option(id: $0.id, name: $0.name) }
    }
}

public struct NativeBudgetEnvelopeFigures: Hashable, Sendable {
    public let ruleID: EntityID<BudgetRule>
    public let categoryID: EntityID<VeyrandiCore.Category>
    public let name: String
    public let limit: Money
    public let capacity: Money
    public let spent: Money?
    public let remaining: Money?
    public let available: Money?
    public let isOver: Bool
    public let exactRemaining: ExactQuantity?
    public let isEstimated: Bool
}

extension NativeBudgetAnalysis {
    public static func availableAmount(_ quantity: ExactQuantity) throws -> Money {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("budget display quantity")
        }
        return try MoneyCalculations.quantize(
            quantity, using: DecimalQuantization(scale: currency.minorUnits, rounding: .floor)
        ).money
    }
}

public enum NativeBudgetEnvelopeAnalysis {
    public static func envelopes(
        _ plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, cutoff: FinancialDate,
        rates: [ExchangeRateBasis] = []
    ) throws -> [NativeBudgetEnvelopeFigures] {
        guard read.ledger.planning.budgets.contains(plan), plan.periods.contains(period) else {
            throw DomainValidationError.conflict
        }
        let names = Dictionary(read.ledger.catalog.categories.map { ($0.id, $0.name) }) { first, _ in first }
        return try plan.rules.filter { $0.limit != nil && $0.metadata.state.hasFinancialEffect }
            .sorted { $0.rank < $1.rank }.map { rule in
                guard let limit = rule.limit, let category = rule.selection.categories.first else {
                    throw DomainValidationError.invalidValue("budget envelope shape")
                }
                let capacity = try plan.envelopeCapacity(rule: rule.id, period: period.id)
                let calculation = try spending(
                    plan, rule: rule, period: period, read: read, cutoff: cutoff, rates: rates)
                let spending = calculation?.spending
                let remaining = try spending.map { try MoneyCalculations.quantity(capacity).subtracting($0) }
                let estimated = NativeBudgetFigure(remaining, converted: calculation?.converted ?? false)?.isEstimated
                return NativeBudgetEnvelopeFigures(
                    ruleID: rule.id, categoryID: category.id, name: names[category.id] ?? "", limit: limit,
                    capacity: capacity, spent: try spending.map { try NativeMoneyDisplay.displayAmount($0).money },
                    remaining: try remaining.map { try NativeMoneyDisplay.displayAmount($0).money },
                    available: try remaining.map(NativeBudgetAnalysis.availableAmount),
                    isOver: remaining?.value.isNegative ?? false, exactRemaining: remaining,
                    isEstimated: estimated ?? false)
            }
    }

    public static func currentPeriod(_ plan: BudgetPlan, today: FinancialDate) -> BudgetPeriod? {
        NativeBudgetPace.currentPeriod(in: plan, today: today)
    }

    private static func spending(  // swiftlint:disable:this function_parameter_count
        _ plan: BudgetPlan, rule: BudgetRule, period: BudgetPeriod, read: FinancialEngineRead, cutoff: FinancialDate,
        rates: [ExchangeRateBasis]
    ) throws -> (spending: ExactQuantity, converted: Bool)? {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: plan.budget.definition.currency, rates: rates)
        var selection = BudgetCalculationSelection()
        selection.rules = [rule]
        let result = try BudgetEngine.evaluate(
            .init(budget: plan.budget, periods: [period], ledger: read.ledger, selection: selection),
            context: context, current: read.basis)
        guard let calculation = result.value?.first(where: { $0.period == period.id }), calculation.isComplete else {
            return nil
        }
        return (calculation.spending, calculation.balanceUsesConversion)
    }
}
