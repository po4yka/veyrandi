enum FundingUseResolution {
    static func effective(in read: FundingRead) throws -> (uses: [FundingUse], coverage: [FundingActualCoverage]) {
        try FundingReassignmentValidation.validate(read.records)
        let allocations = Set(read.records.allocations.map(\.id))
        var components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)] = [:]
        for event in read.records.events where event.metadata.state.hasFinancialEffect {
            for component in event.components {
                let reference = ScopedReference(spaceID: read.basis.spaceID, id: component.id)
                guard components[reference] == nil else { throw DomainValidationError.duplicateIdentity }
                let movements = event.movements.filter { $0.component == reference }
                // A retained deposit is cash-neutral: the deposit exposure already consumed the funding.
                let allowed: Set<ComponentPurpose> = [
                    .expense, .fee, .interest, .assetPrincipal, .debtPrincipal, .depositExposure,
                ]
                let outgoing =
                    allowed.contains(component.purpose)
                    && (movements.allSatisfy { $0.amount.isNegative }
                        || isCardRepayment(component: component, movements: movements, read: read))
                    && !movements.isEmpty
                components[reference] = (component, event.dates.financialDate, outgoing)
            }
        }
        var consumed = FundingConsumptionState()
        var result: [FundingUse] = []
        for use in read.records.uses {
            guard allocations.contains(use.allocation.id) else {
                throw DomainValidationError.missingReference("funding use allocation")
            }
            guard use.metadata.state.hasFinancialEffect else { continue }
            if try consume(use, read: read, components: components, consumed: &consumed) { result.append(use) }
        }
        let coverage = try consumed.validate(components: components, cutoff: read.cutoff)
        return (result, coverage)
    }

    private static func consume(
        _ use: FundingUse, read: FundingRead,
        components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)],
        consumed: inout FundingConsumptionState
    ) throws -> Bool {
        guard case .consumed(let reference) = use.kind else { return true }
        guard let (component, date, outgoing) = components[reference], outgoing else {
            throw DomainValidationError.missingReference("funding consumption actual")
        }
        let value = try consumptionValue(use, component: component, asOf: date, read: read)
        try consumed.include(reference: reference, value: value, policy: read.records.consumptionQuantization[use.id])
        return date <= read.cutoff
    }
    private static func isCardRepayment(
        component: EventComponent, movements: [AccountMovement], read: FundingRead
    ) -> Bool {
        guard component.purpose == .debtPrincipal else { return false }
        let incoming = movements.filter { $0.amount.isPositive }
        let outgoing = movements.filter { $0.amount.isNegative }
        guard !incoming.isEmpty, !outgoing.isEmpty else { return false }
        let credits = incoming.allSatisfy { movement in
            guard let unit = read.records.units.first(where: { $0.id == movement.accountUnit.id }) else { return false }
            return read.records.accounts.contains { $0.id == unit.account.id && $0.type == .credit }
        }
        let liquid = outgoing.allSatisfy { movement in
            guard let unit = read.records.units.first(where: { $0.id == movement.accountUnit.id }) else { return false }
            return read.records.accounts.contains {
                $0.id == unit.account.id && $0.inclusion.liquidFunding && $0.type != .credit
            }
        }
        return credits && liquid
    }

    private static func consumptionValue(
        _ use: FundingUse, component: EventComponent, asOf: FinancialDate, read: FundingRead
    ) throws -> ExactRational {
        let value: ExactRational
        if use.money.currency == component.amount.currency {
            value = ExactRational(use.money.amount)
        } else {
            guard let basis = read.records.consumptionRates[use.id],
                let selected = try ExchangeSelection.select(
                    pair: .init(source: use.money.currency, destination: component.amount.currency),
                    asOf: asOf, rates: [basis])
            else { throw DomainValidationError.currencyMismatch }
            value = try ExactRational(use.money.amount).multiplied(by: selected.multiplier)
        }
        return value
    }

}
