public enum PlanDepositSettlementKind: String, Hashable, Sendable { case returned, retained }
public struct PlanDepositSettlementBasis: Hashable, Sendable {
    public let exposure: ScopedReference<DepositExposure>
    public let actual: ScopedReference<EventComponent>
    public let share: Money
    public let kind: PlanDepositSettlementKind
    public init(
        exposure: ScopedReference<DepositExposure>, actual: ScopedReference<EventComponent>,
        share: Money, kind: PlanDepositSettlementKind
    ) throws {
        try actual.require(spaceID: exposure.spaceID)
        try share.requirePositive()
        self.exposure = exposure
        self.actual = actual
        self.share = share
        self.kind = kind
    }
}
public struct PlanDepositSettlement: DomainEntity, Hashable, Sendable {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let basis: PlanDepositSettlementBasis
    public init(id: EntityID<Self> = .init(), metadata: RecordMetadata, basis: PlanDepositSettlementBasis) throws {
        try basis.exposure.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.basis = basis
    }
}
struct PlanDepositAllocation: Hashable {
    let cost: ScopedReference<CostComponent>
    let actual: ScopedReference<EventComponent>
}
struct PlanDepositState {
    let context: FinancialCalculationContext
    let input: PlanActualInput
    let actuals: PlanActualEngine.Components
    let currentActuals: PlanActualEngine.Components
    var exposure: ExactQuantity
    var disputed: ExactQuantity
    var gaps: [String] = []
    init(
        context: FinancialCalculationContext, input: PlanActualInput,
        actuals: PlanActualEngine.Components, currentActuals: PlanActualEngine.Components
    ) {
        self.context = context
        self.input = input
        self.actuals = actuals
        self.currentActuals = currentActuals
        exposure = PlanningEngineArithmetic.zero(context.reportingCurrency)
        disputed = exposure
    }
    mutating func validate() throws {
        let records = input.records
        try PlanningValidation.unique(records.exposures.map(\.id))
        try PlanningValidation.unique(
            records.exposures.filter { $0.metadata.state.hasFinancialEffect }.map {
                PlanDepositAllocation(cost: $0.cost, actual: $0.payment)
            })
        try PlanningValidation.unique(records.depositSettlements.map(\.id))
        for item in records.exposures where item.metadata.state.hasFinancialEffect {
            try item.metadata.require(spaceID: context.basis.spaceID)
            guard let part = actuals[item.payment.id], part.purpose == .depositExposure else {
                throw DomainValidationError.invalidValue("deposit actual basis")
            }
            let selected = records.links.filter {
                $0.metadata.state.hasFinancialEffect && $0.cost == item.cost && $0.actual == item.payment
            }
            let paid = try PlanningValidation.total(selected.map(\.share), currency: part.amount.currency)
            guard paid == item.amounts.paid else { throw DomainValidationError.invalidValue("deposit plan allocation") }
            try validateDeclared(item)
        }
        try validateSettlementCaps()
    }
    mutating func validateDeclared(_ item: DepositExposure) throws {
        let returned = try settlementTotal(item, kind: .returned, dated: false)
        let retained = try settlementTotal(item, kind: .retained, dated: false)
        if let returned, let retained {
            guard returned.value == ExactRational(item.amounts.returned.amount),
                retained.value == ExactRational(item.amounts.retained.amount)
            else {
                throw DomainValidationError.invalidValue("deposit settlement evidence")
            }
        }
    }
    mutating func settlementTotal(
        _ item: DepositExposure, kind: PlanDepositSettlementKind,
        dated: Bool
    ) throws -> ExactQuantity? {
        let selected = input.records.depositSettlements.filter {
            $0.metadata.state.hasFinancialEffect && $0.basis.exposure.id == item.id && $0.basis.kind == kind
                && (!dated || currentActuals[$0.basis.actual.id] != nil)
        }
        var total = PlanningEngineArithmetic.zero(item.amounts.paid.currency)
        for record in selected {
            guard let converted = try nativeSettlement(record, currency: item.amounts.paid.currency) else {
                gaps.append("deposit settlement FX \(record.id.rawValue)")
                return nil
            }
            total = try total.adding(converted)
        }
        return total
    }
    func nativeSettlement(_ record: PlanDepositSettlement, currency: Currency) throws -> ExactQuantity? {
        let share = record.basis.share
        if share.currency == currency { return MoneyCalculations.quantity(share) }
        guard
            let event = input.ledger.events.first(where: {
                $0.components.contains { $0.id == record.basis.actual.id }
            })
        else { throw DomainValidationError.missingReference("deposit settlement event") }
        guard
            let conversion = try ExchangeSelection.select(
                pair: .init(source: share.currency, destination: currency),
                asOf: event.dates.financialDate, rates: event.content.conversionRates)
        else { return nil }
        return try .init(
            value: ExactRational(share.amount).multiplied(by: conversion.multiplier), unit: .money(currency))
    }
    mutating func project(selected: Set<EntityID<CostComponent>>) throws {
        for item in input.records.exposures
        where item.metadata.state.hasFinancialEffect && selected.contains(item.cost.id) {
            guard currentActuals[item.payment.id] != nil else {
                if input.records.depositSettlements.contains(where: {
                    $0.basis.exposure.id == item.id && currentActuals[$0.basis.actual.id] != nil
                        && $0.metadata.state.hasFinancialEffect
                }) {
                    gaps.append("deposit settlement before financial payment")
                }
                continue
            }
            guard let returned = try settlementTotal(item, kind: .returned, dated: true),
                let retained = try settlementTotal(item, kind: .retained, dated: true)
            else { continue }
            let balance = try MoneyCalculations.quantity(item.amounts.paid).subtracting(returned).subtracting(retained)
            guard !balance.value.isNegative else { throw DomainValidationError.outOfRange("deposit as-of exposure") }
            let converted = try convert(balance)
            let dispute = try context.converted(item.amounts.disputed)
            if let converted, let dispute {
                exposure = try exposure.adding(converted)
                disputed = try disputed.adding(dispute)
            } else {
                gaps.append("deposit exposure FX \(item.id.rawValue)")
            }
        }
        for link in input.records.links where link.metadata.state.hasFinancialEffect {
            guard selected.contains(link.cost.id), currentActuals[link.actual.id]?.purpose == .depositExposure else {
                continue
            }
            if !input.records.exposures.contains(where: {
                $0.payment == link.actual && $0.cost == link.cost && $0.metadata.state.hasFinancialEffect
            }) {
                gaps.append("deposit exposure missing \(link.actual.id.rawValue)")
            }
        }
    }
    func convert(_ value: ExactQuantity) throws -> ExactQuantity? {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.invalidValue("deposit unit") }
        guard let rate = try context.converted(Money(.one, currency: currency)) else { return nil }
        return try rate.scaled(by: value.value)
    }
}
