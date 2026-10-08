extension LifeCalculationEngine {
    public static func business(
        _ read: BusinessCalculationRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<BusinessSummary> {
        try read.source.context.requireCurrent(currentReadBasis)
        try PlanningValidation.unique(read.allocations.map(\.id))
        try PlanningValidation.unique(read.taxes.map { $0.rule.id })
        guard read.allocations.count <= 100000 else { throw DomainValidationError.outOfRange("business allocations") }
        var state = BusinessCalculationState(read: read)
        for allocation in read.allocations { try state.include(allocation) }
        return try state.result()
    }
}

struct BusinessCalculationState {
    let read: BusinessCalculationRead
    var values: [BusinessPurpose: ExactRational] = [:]
    var caps: [ScopedReference<EventComponent>: ExactRational] = [:]
    var records: [CalculationInputRevision] = []
    var gaps: [String] = []

    mutating func include(_ allocation: BusinessAllocation) throws {
        let context = read.source.context
        try allocation.metadata.require(spaceID: context.basis.spaceID)
        records.append(
            try FinancialInputCapture.record(
                .init(spaceID: context.basis.spaceID, id: allocation.id),
                metadata: allocation.metadata, values: [.money(name: "share", value: allocation.definition.share)]))
        guard allocation.metadata.state.hasFinancialEffect else { return }
        if let client = allocation.client {
            guard
                let party = read.source.ledger.catalog.counterparties.first(where: {
                    $0.id == client.id && $0.metadata.state.hasFinancialEffect
                })
            else { throw DomainValidationError.missingReference("business client") }
            guard party.roles.contains(.client) else {
                throw DomainValidationError.invalidValue("business client role")
            }
        }
        let actual = try read.source.component(allocation.component, includeFuture: true)
        let flow = try ReportFlow.kind(component: actual.component, movements: actual.event.movements)
        let limit = try validatePurpose(allocation.definition.purpose, actual: actual, flow: flow)
        let acceptedContext = try FinancialCalculationContext(
            basis: context.basis, cutoff: actual.event.dates.financialDate,
            reportingCurrency: actual.component.amount.currency, rates: actual.event.content.conversionRates)
        guard let native = try acceptedContext.converted(allocation.definition.share) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        let total = try (caps[allocation.component] ?? .zero).adding(native.value)
        guard try ActualClaimCap.isWithin(total, limit: limit) else {
            throw DomainValidationError.outOfRange("business actual shares")
        }
        caps[allocation.component] = total
        guard actual.event.dates.financialDate <= context.cutoff,
            read.period.contains(actual.event.dates.financialDate)
        else { return }
        guard let value = try context.converted(allocation.definition.share) else {
            gaps.append("business-rate:\(allocation.definition.share.currency.code)"); return
        }
        let signed =
            try allocation.definition.purpose == .expense && flow.refund
            ? ExactRational.zero.subtracting(value.value) : value.value
        values[allocation.definition.purpose] = try (values[allocation.definition.purpose] ?? .zero).adding(signed)
    }

    /// Checks the actual against the allocation purpose and returns the amount that allocations may claim.
    private func validatePurpose(
        _ purpose: BusinessPurpose, actual: ResolvedFinancialComponent, flow: ReportFlow
    ) throws -> Money {
        let valid: Bool
        switch purpose {
        case .income: valid = flow.income
        case .expense: valid = flow.expense || flow.refund
        case .assetPurchase:
            valid =
                actual.component.purpose == .assetPrincipal
                && actual.movements.allSatisfy { $0.amount.isNegative }
        case .reimbursement:
            if actual.component.purpose == .debtPrincipal {
                return try DebtCalculationValidation.actualLimit(
                    component: actual.component, movements: actual.movements, direction: .receivable,
                    linkedAccount: nil)
            }
            valid = actual.component.purpose == .depositReturn && actual.movements.allSatisfy { $0.amount.isPositive }
        }
        guard valid else { throw DomainValidationError.invalidValue("business actual purpose") }
        return actual.component.amount
    }

    /// Tax choices whose rule has financial effect and covers the period end. Others are captured and skipped.
    private mutating func applicableTaxes() throws -> [BusinessTaxChoice] {
        let space = read.source.context.basis.spaceID
        var applicable: [BusinessTaxChoice] = []
        for choice in read.taxes {
            guard choice.rule.metadata.state.hasFinancialEffect else {
                records.append(
                    try FinancialInputCapture.record(
                        .init(spaceID: space, id: choice.rule.id), metadata: choice.rule.metadata))
                continue
            }
            if choice.rule.effective.contains(read.period.end) {
                applicable.append(choice)
            } else {
                records.append(
                    try FinancialInputCapture.record(
                        .init(spaceID: space, id: choice.rule.id), metadata: choice.rule.metadata))
                if !gaps.contains("business-tax-rule-not-effective") { gaps.append("business-tax-rule-not-effective") }
            }
        }
        return applicable
    }

    mutating func result() throws -> FinancialCalculationResult<BusinessSummary> {
        for choice in read.taxes {
            try choice.rule.metadata.require(spaceID: read.source.context.basis.spaceID)
        }
        let taxes = try applicableTaxes()
        let context = try read.source.context.capturing(records)
        let unit = NumericUnit.money(context.reportingCurrency)
        let income = ExactQuantity(value: values[.income] ?? .zero, unit: unit)
        let expense = ExactQuantity(value: values[.expense] ?? .zero, unit: unit)
        let profit = try income.subtracting(expense)
        var tax = ExactQuantity(value: .zero, unit: unit)
        var finalContext = context
        if expense.value.isNegative { gaps.append("business-net-negative-expense") }
        let taxProfit = try income.subtracting(
            expense.value.isNegative ? ExactQuantity(value: .zero, unit: unit) : expense)
        for choice in taxes {
            let base = taxBase(choice.base, income: income, profit: taxProfit)
            let result = try LifeCalculationEngine.tax(
                .init(
                    context: finalContext, rule: choice.rule,
                    date: read.period.end, base: base), currentReadBasis: context.basis)
            finalContext = result.calculation.context
            if let amount = result.calculation.value { tax = try tax.adding(amount) }
            gaps += result.calculation.gaps
        }
        if read.period.end > context.cutoff { gaps.append("business-future-period") }
        let summary = try BusinessSummary(
            read: read,
            income: income, expenses: expense,
            reimbursements: .init(value: values[.reimbursement] ?? .zero, unit: unit),
            assets: .init(value: values[.assetPurchase] ?? .zero, unit: unit), profit: profit,
            estimatedTax: tax, afterTax: profit.subtracting(tax))
        return try .init(context: finalContext, formula: "business-user-tax", value: summary, gaps: gaps)
    }

    private func taxBase(_ base: BusinessTaxBase, income: ExactQuantity, profit: ExactQuantity) -> ExactQuantity {
        switch base {
        case .income: income
        case .positiveProfit: .init(value: profit.value.isNegative ? .zero : profit.value, unit: profit.unit)
        case .manual(let amount): amount
        }
    }
}
