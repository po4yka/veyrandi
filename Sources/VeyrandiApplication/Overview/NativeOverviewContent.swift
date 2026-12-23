public import Foundation
public import VeyrandiCore

public struct NativeOverviewTripDefinition: Hashable, Sendable {
    public let name: String
    public let dates: FinancialDateRange
    public let budget: Money

    public init(name: String, dates: FinancialDateRange, budget: Money) throws {
        _ = try ContextDefinition(name: name, kind: .trip, dates: dates)
        guard name.count <= 256, !budget.isNegative else {
            throw DomainValidationError.invalidValue("overview trip inputs")
        }
        try budget.requireEntryPrecision()
        self.name = name; self.dates = dates; self.budget = budget
    }
}

public struct NativeOverviewTrip: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let definition: NativeOverviewTripDefinition
    public let linkedEventIDs: Set<UUID>
    public let isClosed: Bool
    public let extras: NativeTripExtras
    public let evenExpenseIDs: Set<UUID>

    public init(
        id: UUID = UUID(), definition: NativeOverviewTripDefinition, linkedEventIDs: Set<UUID> = [],
        isClosed: Bool = false, extras: NativeTripExtras = .none, evenExpenseIDs: Set<UUID> = []
    ) throws {
        guard linkedEventIDs.count <= 10000 else { throw DomainValidationError.outOfRange("overview links") }
        guard evenExpenseIDs.isSubset(of: linkedEventIDs) else {
            throw DomainValidationError.missingReference("trip even expense")
        }
        let planned = extras.categoryPlan
        guard Set(planned.map(\.category)).count == planned.count, planned.count <= 100 else {
            throw DomainValidationError.invalidValue("trip category plan")
        }
        for row in planned { try row.planned.require(currency: definition.budget.currency) }
        self.id = id; self.definition = definition; self.linkedEventIDs = linkedEventIDs; self.isClosed = isClosed
        self.extras = extras; self.evenExpenseIDs = evenExpenseIDs
    }

    public func with(
        linkedEventIDs links: Set<UUID>? = nil, isClosed closed: Bool? = nil, extras newExtras: NativeTripExtras? = nil,
        evenExpenseIDs even: Set<UUID>? = nil
    ) throws -> Self {
        let links = links ?? linkedEventIDs
        let base = newExtras ?? extras
        let sharing = try NativeTripSharing(
            members: base.sharing.members, payers: base.sharing.payers.filter { links.contains($0.key) },
            settlements: base.sharing.settlements)
        return try .init(
            id: id, definition: definition, linkedEventIDs: links, isClosed: closed ?? isClosed,
            extras: .init(travelCurrency: base.travelCurrency, sharing: sharing, categoryPlan: base.categoryPlan),
            evenExpenseIDs: (even ?? evenExpenseIDs).intersection(links))
    }

    public func requireValidLinks(in read: FinancialEngineRead, scope: NativeOverviewScope) throws {
        try scope.require(read)
        let permitted = Set(read.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.map { $0.id.rawValue })
        guard linkedEventIDs.isSubset(of: permitted) else {
            throw DomainValidationError.missingReference("overview linked event")
        }
    }
}

public enum NativeWorkCost: Hashable, Sendable {
    case plan(UUID)
    case record(EntityID<LedgerEvent>)
    case price(name: String, amount: Money)
}

public enum NativeWorkPayBasis: String, CaseIterable, Hashable, Sendable { case net, gross }

public enum NativeWorkHoursSource: String, CaseIterable, Hashable, Sendable { case shifts, terms }

public enum NativeWorkEarnings: Hashable, Sendable {
    case jobs([EntityID<Job>], pay: NativeWorkPayBasis, hours: NativeWorkHoursSource)
    case entered(netPay: Money, paidHours: ExactDecimal)
}

public struct NativeOverviewWorkInsight: Hashable, Sendable {
    public let cost: NativeWorkCost?
    public let earnings: NativeWorkEarnings
    public let period: FinancialDateRange

    public init(cost: NativeWorkCost?, earnings: NativeWorkEarnings, period: FinancialDateRange) throws {
        switch earnings {
        case .jobs(let jobs, _, _):
            guard jobs.count <= 32, Set(jobs).count == jobs.count else {
                throw DomainValidationError.invalidValue("overview work jobs")
            }
        case .entered(let pay, let hours):
            guard pay.isPositive, hours.isPositive else {
                throw DomainValidationError.invalidValue("overview work pay")
            }
            try pay.requireEntryPrecision()
        }
        if case .price(let name, let amount) = cost {
            _ = try ContextDefinition(name: name, kind: .other)
            guard name.count <= 256, !amount.isNegative else {
                throw DomainValidationError.invalidValue("overview work price")
            }
            try amount.requireEntryPrecision()
        }
        self.cost = cost; self.earnings = earnings; self.period = period
    }
}
