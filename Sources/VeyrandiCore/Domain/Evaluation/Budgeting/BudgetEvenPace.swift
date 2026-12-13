import Foundation

public struct BudgetPlannedCharge: Hashable, Sendable {
    public let day: FinancialDate
    public let amount: ExactQuantity
    public init(day: FinancialDate, amount: ExactQuantity) { self.day = day; self.amount = amount }
}

public enum BudgetPaceStatus: Hashable, Sendable {
    case onPace
    case ahead(ExactQuantity)
    case over
}

public struct BudgetEvenPace: Hashable, Sendable {
    public let capacity: ExactQuantity
    public let period: FinancialDateRange
    public let planned: [BudgetPlannedCharge]
    private let spread: ExactQuantity

    public init(capacity: ExactQuantity, period: FinancialDateRange, planned: [BudgetPlannedCharge]) throws {
        guard case .money = capacity.unit else { throw DomainValidationError.invalidValue("even pace unit") }
        guard
            planned.allSatisfy({
                $0.amount.unit == capacity.unit && period.contains($0.day) && !$0.amount.value.isNegative
            })
        else {
            throw DomainValidationError.invalidValue("even pace planned charge")
        }
        let zero = ExactQuantity(value: .zero, unit: capacity.unit)
        let total = try planned.reduce(zero) { try $0.adding($1.amount) }
        let rest = try capacity.subtracting(total)
        self.capacity = capacity; self.period = period; self.planned = planned
        spread = rest.value.isNegative ? zero : rest
    }

    public func amount(on day: FinancialDate) throws -> ExactQuantity {
        let length = period.start.days(to: period.end) + 1
        let passed = min(max(period.start.days(to: day) + 1, 0), length)
        let share = try ExactRational(ExactDecimal(integer: Int64(passed)))
            .divided(by: ExactRational(ExactDecimal(integer: Int64(length))))
        let due = try planned.filter { $0.day <= day }.reduce(spread.scaled(by: share)) { try $0.adding($1.amount) }
        return due
    }

    public func line() throws -> [ExactQuantity] {
        var values: [ExactQuantity] = []
        var day = period.start
        while day <= period.end {
            values.append(try amount(on: day))
            day = try day.adding(days: 1)
        }
        return values
    }

    public func status(spent: ExactQuantity, on day: FinancialDate) throws -> BudgetPaceStatus {
        guard spent.unit == capacity.unit else { throw DomainValidationError.invalidValue("even pace spent unit") }
        if try spent.value.compared(to: capacity.value) == .orderedDescending { return .over }
        guard try spent.value.compared(to: capacity.value) == .orderedAscending else { return .onPace }
        let pace = try amount(on: day)
        guard try spent.value.compared(to: pace.value) == .orderedDescending else { return .onPace }
        return .ahead(try spent.subtracting(pace))
    }
}

public struct BudgetPlannedPayment: Hashable, Sendable {
    public let day: FinancialDate
    public let amount: Money
    public let category: ScopedReference<Category>?
    public let account: ScopedReference<Account>?
    public init(
        day: FinancialDate, amount: Money, category: ScopedReference<Category>?, account: ScopedReference<Account>?
    ) {
        self.day = day; self.amount = amount; self.category = category; self.account = account
    }
}

extension BudgetEvenPace {
    public static func charges(
        _ payments: [BudgetPlannedPayment], plan: BudgetPlan, period: FinancialDateRange, ledger: LedgerBook,
        context: FinancialCalculationContext
    ) throws -> (charges: [BudgetPlannedCharge], gaps: [String], usesConversion: Bool) {
        let records = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
        let unit = ExactQuantity(value: .zero, unit: .money(plan.budget.definition.currency))
        var charges: [BudgetPlannedCharge] = []
        var usesConversion = false
        var gaps: [String] = []
        let linked = plan.rules.contains {
            $0.metadata.state.hasFinancialEffect && !($0.selection.tags.isEmpty && $0.selection.contexts.isEmpty)
        }
        if linked, !payments.isEmpty { gaps.append("budget planned payment links") }
        for payment in payments where period.contains(payment.day) {
            guard !payment.amount.isNegative else {
                throw DomainValidationError.invalidValue("budget planned payment amount")
            }
            let categories =
                payment.category.map {
                    BudgetEngine.lineage(of: $0, records: records)
                } ?? []
            let slice = BudgetSliceSelection(
                categories: categories, accounts: payment.account.map { [$0] } ?? [], tags: [], contexts: [],
                sharedContexts: [])
            guard try BudgetEngine.selected(plan.rules, slice: slice, gaps: &gaps) else { continue }
            var total = unit
            let before = gaps.count
            try BudgetEngine.add(payment.amount, refund: false, context: context, total: &total, gaps: &gaps)
            if gaps.count == before {
                charges.append(.init(day: payment.day, amount: total))
                if payment.amount.currency != plan.budget.definition.currency { usesConversion = true }
            }
        }
        return (charges, gaps, usesConversion)
    }
}
