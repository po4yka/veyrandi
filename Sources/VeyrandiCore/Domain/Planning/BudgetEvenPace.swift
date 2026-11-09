import Foundation

/// One known planned payment of a budget period: its due day and its full amount in the budget currency.
public struct BudgetPlannedCharge: Hashable, Sendable {
    public let day: FinancialDate
    public let amount: ExactQuantity
    public init(day: FinancialDate, amount: ExactQuantity) { self.day = day; self.amount = amount }
}

public enum BudgetPaceStatus: Hashable, Sendable {
    case onPace
    /// The spending is above the even pace by this exact amount, and the limit is not reached.
    case ahead(ExactQuantity)
    case over
}

/// The even pace of one budget period (owner decision 2026-11-09). Each planned payment counts in full on its due
/// day; the rest of the capacity, never below zero, spreads evenly over the calendar days of the period. Every
/// value is exact; the caller rounds for display.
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

    /// The even-pace amount at the end of `day`: zero before the period and the whole pace after it.
    public func amount(on day: FinancialDate) throws -> ExactQuantity {
        let length = period.start.days(to: period.end) + 1
        let passed = min(max(period.start.days(to: day) + 1, 0), length)
        let share = try ExactRational(ExactDecimal(integer: Int64(passed)))
            .divided(by: ExactRational(ExactDecimal(integer: Int64(length))))
        let due = try planned.filter { $0.day <= day }.reduce(spread.scaled(by: share)) { try $0.adding($1.amount) }
        return due
    }

    /// The even-pace amount of each day of the period, in order.
    public func line() throws -> [ExactQuantity] {
        var values: [ExactQuantity] = []
        var day = period.start
        while day <= period.end {
            values.append(try amount(on: day))
            day = try day.adding(days: 1)
        }
        return values
    }

    /// Over above the capacity; ahead above the even pace while the capacity is not reached; else on pace.
    public func status(spent: ExactQuantity, on day: FinancialDate) throws -> BudgetPaceStatus {
        guard spent.unit == capacity.unit else { throw DomainValidationError.invalidValue("even pace spent unit") }
        if try spent.value.compared(to: capacity.value) == .orderedDescending { return .over }
        guard try spent.value.compared(to: capacity.value) == .orderedAscending else { return .onPace }
        let pace = try amount(on: day)
        guard try spent.value.compared(to: pace.value) == .orderedDescending else { return .onPace }
        return .ahead(try spent.subtracting(pace))
    }
}

/// A planned payment before the budget selects it: its due day, its full amount, and what the budget rules read.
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
    /// The planned payments of `period` that the budget rules select, as they select spending with descendant
    /// categories (F-035): the lowest
    /// rank wins and an excluding rule drops the payment. Each amount converts to the budget currency at the
    /// rates of `context`; a payment without a rate adds a gap and no charge, and a gap leaves the pace unknown.
    /// A planned payment has no tags or contexts, so a budget rule that selects by them adds a gap too. An
    /// estimated planned payment counts at its planned amount.
    public static func charges(
        _ payments: [BudgetPlannedPayment], plan: BudgetPlan, period: FinancialDateRange, ledger: LedgerBook,
        context: FinancialCalculationContext
    ) throws -> (charges: [BudgetPlannedCharge], gaps: [String]) {
        let records = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
        let unit = ExactQuantity(value: .zero, unit: .money(plan.budget.definition.currency))
        var charges: [BudgetPlannedCharge] = []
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
            if gaps.count == before { charges.append(.init(day: payment.day, amount: total)) }
        }
        return (charges, gaps)
    }
}
