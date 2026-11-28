public import VeyrandiCore

public enum NativeCashBudgetFunding {
    public static func run(
        currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> FundingRun {
        var records = FundingRecords()
        records.targets = read.ledger.planning.targets; records.allocations = read.ledger.planning.allocations
        records.uses = read.ledger.planning.uses; records.reassignments = read.ledger.planning.reassignments
        return try FundingEngine.evaluate(
            read: read.fundingRead(cutoff: cutoff, reportingCurrency: currency, records: records),
            currentReadBasis: read.basis)
    }

    public static func sources(in book: LedgerBook, currency: Currency? = nil) -> [NativeCashBudgetSource] {
        book.planning.budgets.compactMap { plan -> NativeCashBudgetSource? in
            guard plan.budget.metadata.state.isActive, plan.budget.definition.mode == .cashAssignment,
                currency == nil || plan.budget.definition.currency == currency,
                let reference = plan.fundingTarget,
                let target = book.planning.targets.first(where: { $0.id == reference.id }),
                target.metadata.state.isActive,
                let selected = plan.rules.first?.selection.categories.first,
                let category = book.catalog.categories.first(where: { $0.id == selected.id })
            else { return nil }
            do {
                return try NativeCashBudgetSource(plan: plan, target: target, category: category)
            } catch {
                NativeFailureLog.record("cash budget source", error)
                return nil
            }
        }
    }

    public static func held(
        _ source: NativeCashBudgetSource, period: BudgetPeriod, run: FundingRun
    ) throws -> Money {
        try outstanding(source, run: run) { $0 == period.definition.dates }
    }

    static func heldThrough(
        _ source: NativeCashBudgetSource, period: BudgetPeriod, run: FundingRun
    ) throws -> Money {
        try outstanding(source, run: run) { $0.start <= period.definition.dates.start }
    }

    static func heldTotal(_ source: NativeCashBudgetSource, run: FundingRun) throws -> Money {
        try outstanding(source, run: run) { _ in true }
    }

    public static func request(
        _ source: NativeCashBudgetSource, period: BudgetPeriod, run: FundingRun
    ) throws -> Money? {
        if case .amountByDate(let due) = source.target.definition.policy, due < run.read.cutoff { return nil }
        let currency = source.plan.budget.definition.currency
        let dates = period.definition.dates
        if case .topUp = source.target.definition.policy {
            let held = try outstanding(source, run: run) { $0.start <= dates.start }
            let plan = try FundingEngine.contributions(
                target: source.target, funded: held, input: .init(asOf: dates.start, slots: [dates.start]))
            return plan.suggestions.first?.money
        }
        let earlier = try outstanding(source, run: run) { $0.start < dates.start }
        let received = try allocations(source, run: run).filter { $0.period == dates }
            .reduce(Money(.zero, currency: currency)) { try $0.adding($1.assignment.money) }
        let periods = source.plan.periods.filter { $0.metadata.state.isActive }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        var slots = periods.map(\.definition.dates.start)
        if case .recurringContribution(_, let every) = source.target.definition.policy {
            slots = slots.enumerated().filter { $0.offset % every == 0 }.map(\.element)
        }
        let plan = try FundingEngine.contributions(
            target: source.target, funded: earlier,
            input: .init(asOf: dates.start, slots: slots))
        guard plan.unavailable == nil,
            let share = plan.suggestions.first(where: { $0.date == dates.start })?.money
        else { return nil }
        let request = try share.subtracting(received)
        return request.isPositive ? request : nil
    }

    public static func inactiveUses(
        _ source: NativeCashBudgetSource, period: BudgetPeriod, run: FundingRun, book: LedgerBook
    ) -> [NativeInactiveLink] {
        let owned = Set(
            allocations(source, run: run).filter { $0.period == period.definition.dates }.map(\.id))
        return run.read.records.uses.compactMap { use in
            guard use.metadata.state.hasFinancialEffect, owned.contains(use.allocation.id),
                case .consumed(let reference) = use.kind, run.inactiveConsumption.contains(reference)
            else { return nil }
            let event = book.events.first { $0.components.contains { $0.id == reference.id } }
            let removed = event.map { !$0.metadata.state.hasFinancialEffect } ?? true
            return .init(
                id: use.id.rawValue, amount: use.money, reason: removed ? .removedRecord : .aboveRecord,
                recordDate: event?.dates.financialDate)
        }
    }

    private static func allocations(_ source: NativeCashBudgetSource, run: FundingRun) -> [FundingAllocation] {
        run.read.records.allocations.filter {
            $0.target.id == source.target.id && $0.metadata.state.hasFinancialEffect
        }
    }

    private static func outstanding(
        _ source: NativeCashBudgetSource, run: FundingRun, where matches: (FinancialDateRange) -> Bool
    ) throws -> Money {
        let currency = source.plan.budget.definition.currency
        return try allocations(source, run: run).filter { $0.period.map(matches) ?? false }
            .reduce(Money(.zero, currency: currency)) { total, allocation in
                guard let value = run.outstanding[allocation.id] else {
                    throw DomainValidationError.invalidState("budget funding outstanding")
                }
                return try total.adding(value)
            }
    }
}
