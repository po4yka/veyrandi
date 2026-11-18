enum FundingUseResolution {
    /// `inactive` names the records whose accepted consumption does not count: a removed record, or a record
    /// that a correction lowered below its consumed total. Their money stays allocated.
    static func effective(in read: FundingRead) throws -> (
        uses: [FundingUse], coverage: [FundingActualCoverage], inactive: Set<ScopedReference<EventComponent>>
    ) {
        try FundingReassignmentValidation.validate(read.records)
        let allocations = Set(read.records.allocations.map(\.id))
        let cardLookup = CardRepaymentLookup(read.records)
        var components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)] = [:]
        var removed: Set<ScopedReference<EventComponent>> = []
        for event in read.records.events {
            guard event.metadata.state.hasFinancialEffect else {
                removed.formUnion(event.components.map { .init(spaceID: read.basis.spaceID, id: $0.id) })
                continue
            }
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
                        || isCardRepayment(component: component, movements: movements, lookup: cardLookup))
                    && !movements.isEmpty
                components[reference] = (component, event.dates.financialDate, outgoing)
            }
        }
        var consumed = FundingConsumptionState()
        var result: [FundingUse] = []
        var inactive: Set<ScopedReference<EventComponent>> = []
        for use in read.records.uses {
            guard allocations.contains(use.allocation.id) else {
                throw DomainValidationError.missingReference("funding use allocation")
            }
            guard use.metadata.state.hasFinancialEffect else { continue }
            // A removed record spent nothing, so its consumption does not count and the money stays allocated.
            if case .consumed(let reference) = use.kind, components[reference] == nil, removed.contains(reference) {
                inactive.insert(reference)
                continue
            }
            if try consume(use, read: read, components: components, consumed: &consumed) { result.append(use) }
        }
        let exceeded = try consumed.removeExceeded(components: components)
        result.removeAll {
            if case .consumed(let reference) = $0.kind { return exceeded.contains(reference) }
            return false
        }
        let coverage = try consumed.validate(components: components, cutoff: read.cutoff)
        return (result, coverage, inactive.union(exceeded))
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
        component: EventComponent, movements: [AccountMovement], lookup: CardRepaymentLookup
    ) -> Bool {
        guard component.purpose == .debtPrincipal else { return false }
        let incoming = movements.filter { $0.amount.isPositive }
        let outgoing = movements.filter { $0.amount.isNegative }
        guard !incoming.isEmpty, !outgoing.isEmpty else { return false }
        let credits = incoming.allSatisfy { lookup.account(of: $0)?.type == .credit }
        let liquid = outgoing.allSatisfy { movement in
            guard let account = lookup.account(of: movement) else { return false }
            return account.inclusion.liquidFunding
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

/// The account of each unit, built once so that classifying a movement does not scan every unit and account.
/// Unit and account IDs are unique in a validated record set, so the first record of an ID is the only one.
struct CardRepaymentLookup {
    private let units: [EntityID<AccountUnit>: AccountUnit]
    private let accounts: [EntityID<Account>: Account]

    init(_ records: FundingRecords) {
        units = Dictionary(records.units.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        accounts = Dictionary(records.accounts.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func unit(_ id: EntityID<AccountUnit>) -> AccountUnit? { units[id] }
    func account(_ id: EntityID<Account>) -> Account? { accounts[id] }
    func account(of movement: AccountMovement) -> Account? {
        units[movement.accountUnit.id].flatMap { accounts[$0.account.id] }
    }
}
