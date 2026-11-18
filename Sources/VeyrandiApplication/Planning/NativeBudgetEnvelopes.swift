import Foundation
public import VeyrandiCore

/// One category envelope of the budget editor. The rule ID stays the same across edits, so limit moves stay attached.
public struct NativeBudgetEnvelopeInput: Hashable, Sendable {
    public let ruleID: EntityID<BudgetRule>
    public let categoryID: EntityID<VeyrandiCore.Category>
    /// A typed category: the save creates an expense category with this name and `categoryID`.
    public let newCategoryName: String?
    public init(
        ruleID: EntityID<BudgetRule> = .init(), categoryID: EntityID<VeyrandiCore.Category>,
        newCategoryName: String? = nil
    ) {
        self.ruleID = ruleID; self.categoryID = categoryID; self.newCategoryName = newCategoryName
    }
}

/// The categories that can get a new envelope.
public enum NativeBudgetEnvelopeCategories {
    public struct Option: Hashable, Sendable {
        public let id: EntityID<VeyrandiCore.Category>
        public let name: String
    }

    /// Active expense categories of the read, sorted by name, without the categories in `excluding` and their
    /// ancestors and descendants. An envelope counts the spending of descendants, so a related one counts it twice.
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

/// The figures of one envelope in one period. `spent` and `remaining` are display amounts, quantized half-even once;
/// they are nil when the spending calculation is incomplete.
public struct NativeBudgetEnvelopeFigures: Hashable, Sendable {
    public let ruleID: EntityID<BudgetRule>
    public let categoryID: EntityID<VeyrandiCore.Category>
    public let name: String
    public let limit: Money
    public let capacity: Money
    public let spent: Money?
    public let remaining: Money?
    /// The remaining capacity rounded down to the currency minor units, so Cover accepts every shown amount.
    public let available: Money?
    public let isOver: Bool
    /// The exact capacity minus spending. Checks use this value, never the display amount.
    let exactRemaining: ExactQuantity?
}

extension NativeBudgetAnalysis {
    /// `quantity` rounded down to the currency minor units. A move of this amount never exceeds `quantity`.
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
    /// The envelopes of `plan` in rank order, for `period`, from the spending of `read` through `cutoff`.
    public static func envelopes(
        _ plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead, cutoff: FinancialDate,
        rates: [ExchangeRateBasis] = []
    ) throws -> [NativeBudgetEnvelopeFigures] {
        guard read.ledger.planning.budgets.contains(plan), plan.periods.contains(period) else {
            throw DomainValidationError.conflict
        }
        let names = Dictionary(read.ledger.catalog.categories.map { ($0.id, $0.name) }) { first, _ in first }
        // A rule without financial effect is no envelope and has no capacity.
        return try plan.rules.filter { $0.limit != nil && $0.metadata.state.hasFinancialEffect }
            .sorted { $0.rank < $1.rank }.map { rule in
                guard let limit = rule.limit, let category = rule.selection.categories.first else {
                    throw DomainValidationError.invalidValue("budget envelope shape")
                }
                let capacity = try plan.envelopeCapacity(rule: rule.id, period: period.id)
                let spending = try spending(plan, rule: rule, period: period, read: read, cutoff: cutoff, rates: rates)
                let remaining = try spending.map { try MoneyCalculations.quantity(capacity).subtracting($0) }
                return NativeBudgetEnvelopeFigures(
                    ruleID: rule.id, categoryID: category.id, name: names[category.id] ?? "", limit: limit,
                    capacity: capacity, spent: try spending.map { try NativeBudgetAnalysis.displayAmount($0).money },
                    remaining: try remaining.map { try NativeBudgetAnalysis.displayAmount($0).money },
                    available: try remaining.map(NativeBudgetAnalysis.availableAmount),
                    isOver: remaining?.value.isNegative ?? false, exactRemaining: remaining)
            }
    }

    /// The period that contains `today`, else the first period before it starts, else the last one.
    public static func currentPeriod(_ plan: BudgetPlan, today: FinancialDate) -> BudgetPeriod? {
        NativeBudgetPace.currentPeriod(in: plan, today: today)
    }

    /// The exact spending of one envelope category, through the same budget engine and conversion rules as the
    /// budget total. Nil when a gap affects the period.
    private static func spending(  // swiftlint:disable:this function_parameter_count
        _ plan: BudgetPlan, rule: BudgetRule, period: BudgetPeriod, read: FinancialEngineRead, cutoff: FinancialDate,
        rates: [ExchangeRateBasis]
    ) throws -> ExactQuantity? {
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
        return calculation.spending
    }
}
