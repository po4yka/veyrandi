import Foundation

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
    public static let stableTag = "PlanDepositSettlement"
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
    var order: String { cost.id.rawValue.uuidString + actual.id.rawValue.uuidString }
}
extension Dictionary where Key == ScopedReference<EventComponent> {
    /// Entries in ascending actual identifier order, so the first defect found does not depend on hashing.
    func inIdentifierOrder() -> [(key: Key, value: Value)] {
        sorted { $0.key.id.rawValue.uuidString < $1.key.id.rawValue.uuidString }
    }
}
extension Dictionary where Key == PlanDepositAllocation {
    func inIdentifierOrder() -> [(key: Key, value: Value)] { sorted { $0.key.order < $1.key.order } }
}
struct PlanDepositState {
    let context: FinancialCalculationContext
    let input: PlanActualInput
    let actuals: PlanActualEngine.Components
    let currentActuals: PlanActualEngine.Components
    let linksByAllocation: [PlanDepositAllocation: [PlanActualLink]]
    let settlementsByExposure: [EntityID<DepositExposure>: [PlanDepositSettlement]]
    let exposureAllocations: Set<PlanDepositAllocation>
    let exposureCosts: Set<ScopedReference<CostComponent>>
    let eventsByComponent: [EntityID<EventComponent>: LedgerEvent]
    var exposure: ExactQuantity
    var disputed: ExactQuantity
    var refundedTotal: ExactQuantity
    var retainedTotal: ExactQuantity
    var gaps: [String] = []
    init(
        context: FinancialCalculationContext, input: PlanActualInput,
        actuals: PlanActualEngine.Components, currentActuals: PlanActualEngine.Components
    ) {
        self.context = context
        self.input = input
        self.actuals = actuals
        self.currentActuals = currentActuals
        let records = input.records
        linksByAllocation = Dictionary(
            grouping: records.links.filter { $0.metadata.state.hasFinancialEffect },
            by: { PlanDepositAllocation(cost: $0.cost, actual: $0.actual) })
        settlementsByExposure = Dictionary(
            grouping: records.depositSettlements.filter { $0.metadata.state.hasFinancialEffect },
            by: \.basis.exposure.id)
        exposureAllocations = Set(
            records.exposures.filter { $0.metadata.state.hasFinancialEffect }.map {
                PlanDepositAllocation(cost: $0.cost, actual: $0.payment)
            })
        exposureCosts = Set(records.exposures.filter { $0.metadata.state.hasFinancialEffect }.map(\.cost))
        eventsByComponent = Dictionary(
            input.ledger.events.flatMap { event in event.components.map { ($0.id, event) } },
            uniquingKeysWith: { first, _ in first })
        exposure = PlanningEngineArithmetic.zero(context.reportingCurrency)
        disputed = exposure
        refundedTotal = exposure
        retainedTotal = exposure
    }
    /// The purposes whose actuals are deposit movements and so belong to deposit costs.
    static let purposes: Set<ComponentPurpose> = [.depositExposure, .depositReturn, .retainedDeposit]
    /// Whether the deposit projection values this link, instead of the generic link totals.
    func settles(_ link: PlanActualLink, purpose: ComponentPurpose) -> Bool {
        [.depositReturn, .retainedDeposit].contains(purpose) && exposureCosts.contains(link.cost)
    }
    mutating func validate() throws {
        let records = input.records
        try PlanningValidation.unique(records.exposures.map(\.id))
        try PlanningValidation.unique(
            records.exposures.filter { $0.metadata.state.hasFinancialEffect }.map {
                PlanDepositAllocation(cost: $0.cost, actual: $0.payment)
            })
        try PlanningValidation.unique(records.depositSettlements.map(\.id))
        let depositCosts = Set(
            records.costs.filter { $0.metadata.state.hasFinancialEffect && $0.definition.kind == .deposit }.map(\.id))
        for item in records.exposures where item.metadata.state.hasFinancialEffect {
            try item.metadata.require(spaceID: context.basis.spaceID)
            guard depositCosts.contains(item.cost.id) else {
                throw DomainValidationError.invalidValue("deposit exposure cost")
            }
            guard let part = actuals[item.payment.id], part.purpose == .depositExposure else {
                throw DomainValidationError.invalidValue("deposit actual basis")
            }
            let selected = linksByAllocation[PlanDepositAllocation(cost: item.cost, actual: item.payment)] ?? []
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
        let selected = (settlementsByExposure[item.id] ?? []).filter {
            $0.basis.kind == kind && (!dated || currentActuals[$0.basis.actual.id] != nil)
        }
        let currency = item.amounts.paid.currency
        var total = PlanningEngineArithmetic.zero(currency)
        for record in selected {
            guard let converted = try nativeSettlement(record, currency: currency) else {
                if dated { gaps.append("deposit settlement FX \(record.id.rawValue)") }
                return nil
            }
            total = try total.adding(converted)
        }
        // One half-even quantization to the minor unit, so the total is comparable with a declared Money amount.
        let rounded = try total.value.quantized(using: DecimalQuantization(scale: currency.minorUnits)).value
        return MoneyCalculations.quantity(Money(rounded, currency: currency))
    }
    func nativeSettlement(_ record: PlanDepositSettlement, currency: Currency) throws -> ExactQuantity? {
        let share = record.basis.share
        if share.currency == currency { return MoneyCalculations.quantity(share) }
        guard let event = eventsByComponent[record.basis.actual.id] else {
            throw DomainValidationError.missingReference("deposit settlement event")
        }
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
                if (settlementsByExposure[item.id] ?? []).contains(where: {
                    currentActuals[$0.basis.actual.id] != nil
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
            let returnedValue = try convert(returned)
            let retainedValue = try convert(retained)
            if let converted, let dispute, let returnedValue, let retainedValue {
                exposure = try exposure.adding(converted)
                disputed = try disputed.adding(dispute)
                refundedTotal = try refundedTotal.adding(returnedValue)
                retainedTotal = try retainedTotal.adding(retainedValue)
            } else {
                gaps.append("deposit exposure FX \(item.id.rawValue)")
            }
        }
        for link in input.records.links where link.metadata.state.hasFinancialEffect {
            guard selected.contains(link.cost.id), let purpose = currentActuals[link.actual.id]?.purpose,
                Self.purposes.contains(purpose)
            else { continue }
            let hasExposure =
                purpose == .depositExposure
                ? exposureAllocations.contains(PlanDepositAllocation(cost: link.cost, actual: link.actual))
                : exposureCosts.contains(link.cost)
            if !hasExposure { gaps.append("deposit exposure missing \(link.actual.id.rawValue)") }
        }
    }
    func convert(_ value: ExactQuantity) throws -> ExactQuantity? {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.invalidValue("deposit unit") }
        guard let rate = try context.converted(Money(.one, currency: currency)) else { return nil }
        return try rate.scaled(by: value.value)
    }
}
