enum FundingUseResolution {
    static func effective(in read: FundingRead) throws -> [FundingUse] {
        try FundingReassignmentValidation.validate(read.records)
        let allocations = Set(read.records.allocations.map(\.id))
        var components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)] = [:]
        for event in read.records.events where event.metadata.state.hasFinancialEffect {
            for component in event.components {
                let reference = ScopedReference(spaceID: read.basis.spaceID, id: component.id)
                guard components[reference] == nil else { throw DomainValidationError.duplicateIdentity }
                let movements = event.movements.filter { $0.component == reference }
                let allowed: Set<ComponentPurpose> = [
                    .expense, .fee, .interest, .assetPrincipal, .debtPrincipal,
                    .depositExposure, .retainedDeposit,
                ]
                let outgoing =
                    !movements.isEmpty && movements.allSatisfy { $0.amount.isNegative }
                    && allowed.contains(component.purpose)
                components[reference] = (component, event.dates.financialDate, outgoing)
            }
        }
        var used: [ScopedReference<EventComponent>: ExactRational] = [:]
        var result: [FundingUse] = []
        for use in read.records.uses {
            guard allocations.contains(use.allocation.id) else {
                throw DomainValidationError.missingReference("funding use allocation")
            }
            guard use.metadata.state.hasFinancialEffect else { continue }
            if try consume(use, read: read, components: components, used: &used) { result.append(use) }
        }
        return result
    }

    private static func consume(
        _ use: FundingUse, read: FundingRead,
        components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)],
        used: inout [ScopedReference<EventComponent>: ExactRational]
    ) throws -> Bool {
        guard case .consumed(let reference) = use.kind else { return true }
        guard let (component, date, outgoing) = components[reference], outgoing else {
            throw DomainValidationError.missingReference("funding consumption actual")
        }
        let rates = read.records.consumptionRates[use.id].map { [$0] } ?? []
        guard let value = try FundingArithmetic.converted(use.money, to: component.amount.currency, rates: rates) else {
            throw DomainValidationError.currencyMismatch
        }
        let total = try (used[reference] ?? .zero).adding(value)
        guard try total.compared(to: ExactRational(component.amount.amount)) != .orderedDescending else {
            throw DomainValidationError.outOfRange("funding actual consumption")
        }
        used[reference] = total
        return date <= read.cutoff
    }
}
