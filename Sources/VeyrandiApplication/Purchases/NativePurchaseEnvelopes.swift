public import VeyrandiCore

public enum NativePurchaseEnvelopes {
    static func line(
        for category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope> {
        for plan in plans(covering: category, read: read) {
            if let found = try reading(plan, read: read, rates: rates, today: today) { return found }
        }
        return .unavailable(.noBudget)
    }

    private static func plans(
        covering category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead
    ) -> [BudgetPlan] {
        read.ledger.planning.budgets.filter { plan in
            let covers = plan.rules.contains { rule in rule.selection.categories.contains { $0.id == category } }
            return plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit && covers
        }
    }

    private static func reading(
        _ plan: BudgetPlan, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope>? {
        guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today) else { return nil }
        let pace = try NativeBudgetPace.make(plan: plan, period: period, read: read, today: today, rates: rates ?? [])
        if let remaining = pace.remaining {
            return .value(
                .init(
                    name: plan.budget.definition.name, period: pace.period, remaining: remaining.money,
                    exactRemaining: remaining.exact, isEstimated: remaining.isEstimated))
        }
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates ?? [])
        let calculations = evaluation.calculation.value ?? []
        guard let missing = missingRates(plan, period: period, calculations: calculations) else { return nil }
        let currency = plan.budget.definition.currency
        let todayRates = try NativeRatesToday(read: read, rates: rates, today: today, reportingCurrency: currency)
        return .unavailable(todayRates.gap(missing, to: currency))
    }

    private static func missingRates(
        _ plan: BudgetPlan, period: BudgetPeriod, calculations: [BudgetPeriodCalculation]
    ) -> [Currency]? {
        guard var index = calculations.firstIndex(where: { $0.period == period.id }) else { return nil }
        let limits = plan.periods.reduce(into: [EntityID<BudgetPeriod>: Money?]()) { $0[$1.id] = $1.definition.limit }
        var missing: Set<Currency> = []
        while true {
            let calculation = calculations[index]
            let causes = calculation.gapCauses
            guard !causes.hasOther else { return nil }
            missing.formUnion(causes.missingRates)
            guard causes.capacityUnknown else { break }
            guard index > 0, limits[calculation.period] ?? nil != nil else { return nil }
            index -= 1
        }
        return missing.isEmpty ? nil : Array(missing)
    }

    public static func payees(named name: String, in ledger: LedgerBook) -> Set<EntityID<Counterparty>> {
        let name = name.caseKey
        return Set(ledger.catalog.counterparties.filter { $0.name.caseKey == name }.map(\.id))
    }

    public static func category(forMerchant merchant: String, ledger: LedgerBook) -> EntityID<VeyrandiCore.Category>? {
        let payees = payees(named: merchant, in: ledger)
        guard !payees.isEmpty else { return nil }
        let events = ledger.events.filter { $0.metadata.state.isActive }.sorted {
            $0.dates.financialDate > $1.dates.financialDate
        }
        for event in events {
            for component in event.components where component.purpose == .expense {
                guard let payee = component.counterparty?.id, payees.contains(payee) else { continue }
                let split = event.content.classifications.first { $0.component.id == component.id }
                if let category = split?.category?.id { return category }
            }
        }
        return nil
    }
}
