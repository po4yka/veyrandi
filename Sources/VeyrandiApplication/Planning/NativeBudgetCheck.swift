import Foundation
public import VeyrandiCore

/// A warning of the budget editor. Warnings never block Save.
public struct NativeBudgetWarning: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case noIncome(limits: Money)
        case overIncome(limits: Money, income: Money)
        case overCash(limits: Money, cash: Money)
        case belowSpent(rule: EntityID<BudgetRule>, name: String, spent: Money, limit: Money)
        case unbudgeted(count: Int, spent: Money)
    }
    public let kind: Kind
    public var isInformation: Bool {
        if case .unbudgeted = kind { return true }
        return false
    }
    public init(kind: Kind) { self.kind = kind }
}

/// Calculates the Check group from the draft and the accepted read. Comparisons use exact values; displayed amounts
/// are quantized half-even once. A missing rate or an incomplete calculation skips the warning that needs it.
public enum NativeBudgetCheck {
    public static func warnings(
        input: NativeBudgetInput, amounts: NativeBudgetAmounts?, read: FinancialEngineRead,
        rates: [ExchangeRateBasis], today: FinancialDate
    ) -> [NativeBudgetWarning] {
        guard let currency = input.currency, input.spaceID == read.ledger.spaceID else { return [] }
        let rates = rates.filter { $0.provenance.date <= today }
        let limits = amounts.flatMap { try? total(input, amounts: $0, currency: currency) }
        let spending = try? periodSpending(input, read: read, rates: rates, currency: currency, today: today)
        var result: [NativeBudgetWarning] = []
        if let limits, let spending, let income = spending.income {
            if limits.isPositive, !income.value.isPositive {
                result.append(.init(kind: .noIncome(limits: limits)))
            } else if let shown = try? display(income), (try? exceeds(limits, income)) == true {
                result.append(.init(kind: .overIncome(limits: limits, income: shown)))
            }
        }
        let cash = try? eligibleCash(read: read, rates: rates, currency: currency, today: today)
        if let limits, let cash, (try? exceeds(limits, cash)) == true, let shown = try? display(cash) {
            result.append(.init(kind: .overCash(limits: limits, cash: shown)))
        }
        if let spending, !input.envelopes.isEmpty {
            result += (try? envelopeWarnings(input, amounts: amounts, spending: spending, read: read)) ?? []
        }
        return result
    }

    private static func total(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts, currency: Currency
    ) throws -> Money {
        guard !input.envelopes.isEmpty else {
            try amounts.limit.require(currency: currency)
            return amounts.limit
        }
        var sum = Money(.zero, currency: currency)
        for envelope in input.envelopes {
            guard let amount = amounts.envelopes[envelope.ruleID], amount.currency == currency else { continue }
            sum = try sum.adding(amount)
        }
        return sum
    }

    private static func exceeds(_ limits: Money, _ amount: ExactQuantity) throws -> Bool {
        try MoneyCalculations.quantity(limits).value.compared(to: amount.value) == .orderedDescending
    }

    private static func display(_ amount: ExactQuantity) throws -> Money {
        try NativeBudgetAnalysis.displayAmount(amount).money
    }

    /// The income and the spending per category of the draft period through today.
    private struct PeriodSpending {
        let income: ExactQuantity?
        let categories: [EntityID<VeyrandiCore.Category>: ExactQuantity]
    }

    /// The period of the draft schedule with the rule of `NativeBudgetPace.currentPeriod`: the one that contains
    /// today, else the first one before it starts, else the last one. Nil before the first period starts.
    private static func periodSpending(
        _ input: NativeBudgetInput, read: FinancialEngineRead, rates: [ExchangeRateBasis], currency: Currency,
        today: FinancialDate
    ) throws -> PeriodSpending? {
        let periods = try BudgetPeriodEngine.periods(
            anchor: input.anchor, cycle: input.cycle, within: .init(start: input.anchor, end: input.horizonEnd))
        guard let first = periods.first, first.start <= today,
            let period = periods.first(where: { $0.contains(today) }) ?? periods.last
        else { return nil }
        let calculated = try NativeFinancialReport.calculate(
            read: read, query: .init(period: .init(start: period.start, end: min(period.end, today))), cutoff: today,
            reportingCurrency: currency, rates: rates)
        guard let report = calculated.value, report.flowTotalsComplete else { return nil }
        var categories: [EntityID<VeyrandiCore.Category>: ExactQuantity] = [:]
        for group in try report.grouped(by: .category) {
            if case .category(let reference?) = group.key { categories[reference.id] = group.netSpending }
        }
        return .init(income: report.totals.income, categories: categories)
    }

    /// The sum of the eligible liquid balances in the budget currency, clamped at zero. Nil without a full basis.
    private static func eligibleCash(
        read: FinancialEngineRead, rates: [ExchangeRateBasis], currency: Currency, today: FinancialDate
    ) throws -> ExactQuantity? {
        var records = FundingRecords()
        // Funding accepts one rate for each pair; the rate history holds one for each day.
        records.rates = try NativeGoalAnalysis.selectedRates(rates, cutoff: today)
        let run = try FundingEngine.evaluate(
            read: read.fundingRead(cutoff: today, reportingCurrency: currency, records: records),
            currentReadBasis: read.basis)
        let complete = run.gaps.allSatisfy {
            if case .ineligibleSource = $0 { return true }
            return false
        }
        guard complete else { return nil }
        return run.netCash.value.isNegative ? ExactQuantity(value: .zero, unit: run.netCash.unit) : run.netCash
    }

    /// Below-spent warnings in envelope order, then the unbudgeted information row.
    private static func envelopeWarnings(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts?, spending: PeriodSpending, read: FinancialEngineRead
    ) throws -> [NativeBudgetWarning] {
        let categories = Dictionary(read.ledger.catalog.categories.map { ($0.id, $0) }) { first, _ in first }
        let covered = Set(input.envelopes.map(\.categoryID))
        // A report row names the leaf category; an envelope of a parent category also counts its descendants.
        func envelope(of category: EntityID<VeyrandiCore.Category>) -> EntityID<VeyrandiCore.Category>? {
            var current: EntityID<VeyrandiCore.Category>? = category
            var seen: Set<EntityID<VeyrandiCore.Category>> = []
            while let id = current, seen.insert(id).inserted {
                if covered.contains(id) { return id }
                current = categories[id]?.parent?.id
            }
            return nil
        }
        var perEnvelope: [EntityID<VeyrandiCore.Category>: ExactQuantity] = [:]
        var unbudgeted: [ExactQuantity] = []
        for (category, amount) in spending.categories {
            if let owner = envelope(of: category) {
                perEnvelope[owner] = try perEnvelope[owner].map { try $0.adding(amount) } ?? amount
            } else if amount.value.isPositive {
                unbudgeted.append(amount)
            }
        }
        var result: [NativeBudgetWarning] = []
        for item in input.envelopes {
            guard let limit = amounts?.envelopes[item.ruleID], let spent = perEnvelope[item.categoryID],
                try spent.value.compared(to: MoneyCalculations.quantity(limit).value) == .orderedDescending
            else { continue }
            let shown = try display(spent)
            result.append(
                .init(
                    kind: .belowSpent(
                        rule: item.ruleID, name: categories[item.categoryID]?.name ?? "", spent: shown, limit: limit)))
        }
        if let first = unbudgeted.first {
            let sum = try unbudgeted.dropFirst().reduce(first) { try $0.adding($1) }
            result.append(.init(kind: .unbudgeted(count: unbudgeted.count, spent: try display(sum))))
        }
        return result
    }
}
