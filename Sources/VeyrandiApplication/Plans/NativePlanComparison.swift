public import Foundation
public import VeyrandiCore

/// Options side by side over the one horizon of the plan, in one currency. A missing price leaves its total nil.
public struct NativePlanComparison: Hashable, Sendable {
    public struct Row: Hashable, Sendable, Identifiable {
        public let id: EntityID<PlanVariant>
        public let name: String
        public let total: Money?
    }

    public let horizonMonths: Int
    public let rows: [Row]
    /// The first option minus the second; nil when either total is unknown or only one option exists.
    public let difference: Money?
    public let complete: Bool

    public static func compare(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) throws -> Self {
        let selected = try NativeGoalAnalysis.selectedRates(rates, cutoff: cutoff)
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: reporting, rates: selected)
        let horizon = try FinancialDateRange(
            start: cutoff, end: NativePayInPartsSchedule.month(cutoff, plus: plan.horizonMonths))
        var results: [FinancialCalculationResult<PlanCostCalculation>] = []
        var rows: [Row] = []
        for option in plan.options {
            let result = try NativePlanProjection.evaluate(
                plan, option: option.id, context: context, read: read, horizon: horizon)
            results.append(result)
            let total = result.gaps.isEmpty ? result.value?.cash.target : nil
            rows.append(
                .init(
                    id: option.id, name: option.name,
                    total: try total.map {
                        try MoneyCalculations.quantize($0, using: .init(scale: reporting.minorUnits)).money
                    }))
        }
        var difference: Money?
        if results.count >= 2 {
            let compared = try PlanComparisonEngine.compare(
                results[0], results[1],
                basis: .init(
                    horizon: horizon,
                    includedCosts: [.item, .tax, .fee, .delivery, .contingency, .deposit, .runningCost]),
                current: read.basis)
            if compared.gaps.isEmpty, let target = compared.value?.target {
                difference = try MoneyCalculations.quantize(target, using: .init(scale: reporting.minorUnits)).money
            }
        }
        return .init(
            horizonMonths: plan.horizonMonths, rows: rows, difference: difference,
            complete: rows.allSatisfy { $0.total != nil })
    }

    /// Selects an option after the user reviewed it. It revises estimates only; it buys nothing.
    public static func choose(
        _ option: EntityID<PlanVariant>, in plan: NativePlan, at instant: Date
    ) throws -> NativePlan {
        var next = plan
        next.selectedOption = option
        next.updatedAt = max(instant, plan.createdAt)
        try NativeLifeRules.validate(next)
        return next
    }
}
