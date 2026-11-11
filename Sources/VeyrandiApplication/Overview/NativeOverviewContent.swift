public import Foundation
public import VeyrandiCore

public struct NativeOverviewTripDefinition: Hashable, Sendable {
    public let name: String
    public let kind: ContextKind
    public let dates: FinancialDateRange
    public let budget: Money

    public init(name: String, kind: ContextKind, dates: FinancialDateRange, budget: Money) throws {
        _ = try ContextDefinition(name: name, kind: kind, dates: dates)
        guard name.count <= 256, !budget.isNegative else {
            throw DomainValidationError.invalidValue("overview trip inputs")
        }
        try budget.requireEntryPrecision()
        self.name = name; self.kind = kind; self.dates = dates; self.budget = budget
    }
}

public struct NativeOverviewTrip: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let definition: NativeOverviewTripDefinition
    public let linkedEventIDs: Set<UUID>
    public let isClosed: Bool
    public let extras: NativeTripExtras

    public init(
        id: UUID = UUID(), definition: NativeOverviewTripDefinition, linkedEventIDs: Set<UUID> = [],
        isClosed: Bool = false, extras: NativeTripExtras = .none
    ) throws {
        guard linkedEventIDs.count <= 10000 else { throw DomainValidationError.outOfRange("overview links") }
        let planned = extras.categoryPlan
        guard Set(planned.map(\.category)).count == planned.count, planned.count <= 100 else {
            throw DomainValidationError.invalidValue("trip category plan")
        }
        for row in planned { try row.planned.require(currency: definition.budget.currency) }
        self.id = id; self.definition = definition; self.linkedEventIDs = linkedEventIDs; self.isClosed = isClosed
        self.extras = extras
    }

    /// The same trip with other links, closed state, or extras. Payers of unlinked records are dropped.
    public func with(
        linkedEventIDs links: Set<UUID>? = nil, isClosed closed: Bool? = nil, extras newExtras: NativeTripExtras? = nil
    ) throws -> Self {
        let links = links ?? linkedEventIDs
        let base = newExtras ?? extras
        let sharing = try NativeTripSharing(
            members: base.sharing.members, payers: base.sharing.payers.filter { links.contains($0.key) },
            settlements: base.sharing.settlements)
        return try .init(
            id: id, definition: definition, linkedEventIDs: links, isClosed: closed ?? isClosed,
            extras: .init(travelCurrency: base.travelCurrency, sharing: sharing, categoryPlan: base.categoryPlan))
    }

    public func requireValidLinks(in read: FinancialEngineRead, scope: NativeOverviewScope) throws {
        try scope.require(read)
        let permitted = Set(read.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.map { $0.id.rawValue })
        guard linkedEventIDs.isSubset(of: permitted) else {
            throw DomainValidationError.missingReference("overview linked event")
        }
    }
}

/// Explicit personal earnings and paid hours from one period. These inputs do not create paid income.
public struct NativeOverviewWorkInsight: Hashable, Sendable {
    public let name: String
    public let cost: Money
    public let netPay: Money
    public let paidHours: ExactDecimal
    public let period: FinancialDateRange

    public init(name: String, cost: Money, netPay: Money, paidHours: ExactDecimal, period: FinancialDateRange) throws {
        _ = try ContextDefinition(name: name, kind: .other)
        guard name.count <= 256, !cost.isNegative, netPay.isPositive, paidHours.isPositive else {
            throw DomainValidationError.invalidValue("overview work inputs")
        }
        try cost.requireEntryPrecision(); try netPay.requireEntryPrecision()
        self.name = name; self.cost = cost; self.netPay = netPay; self.paidHours = paidHours; self.period = period
    }

    public func calculate(
        read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> FinancialCalculationResult<FinancialEquivalent> {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: cost.currency, rates: rates)
        return try FinancialEquivalentEngine.earning(
            context: context, current: read.basis, cost: cost,
            earnings: [.init(period: period, netIncome: netPay, matchedHours: ExactRational(paidHours))])
    }
}
