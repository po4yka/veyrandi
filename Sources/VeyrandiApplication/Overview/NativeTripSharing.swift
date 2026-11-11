public import Foundation
public import VeyrandiCore

/// One payment of a settlement between two members, by member index.
public struct NativeTripTransfer: Hashable, Sendable {
    public let from: Int
    public let recipient: Int
    public let amount: Money

    public init(from: Int, recipient: Int, amount: Money) throws {
        guard from != recipient, from >= 0, recipient >= 0 else {
            throw DomainValidationError.invalidValue("trip transfer")
        }
        try amount.requirePositive()
        self.from = from
        self.recipient = recipient
        self.amount = amount
    }
}

/// A Settle up that the members confirmed. It records who paid whom; it writes no ledger transaction.
public struct NativeTripSettlement: Hashable, Sendable {
    public let day: FinancialDate
    public let transfers: [NativeTripTransfer]

    public init(day: FinancialDate, transfers: [NativeTripTransfer]) {
        self.day = day
        self.transfers = transfers
    }
}

/// Members of a shared trip, who paid each linked record, and the settlements. Member 0 is the person.
public struct NativeTripSharing: Hashable, Sendable {
    public let members: [String]
    /// The payer of a linked record by its event id; a record without an entry was paid by member 0.
    public let payers: [UUID: Int]
    public let settlements: [NativeTripSettlement]

    public static let maximumMembers = 20

    public init(members: [String] = [], payers: [UUID: Int] = [:], settlements: [NativeTripSettlement] = []) throws {
        let names = members.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard names.count <= Self.maximumMembers, names.allSatisfy({ !$0.isEmpty && $0.count <= 80 }),
            Set(names.map { $0.lowercased() }).count == names.count,
            payers.values.allSatisfy({ $0 >= 0 && $0 < max(names.count, 1) }),
            settlements.allSatisfy({ $0.transfers.allSatisfy { $0.from < names.count && $0.recipient < names.count } })
        else { throw DomainValidationError.invalidValue("trip sharing") }
        self.members = names
        self.payers = payers
        self.settlements = settlements
    }

    public static let none = Self.plain()

    private static func plain() -> Self {
        guard let value = try? Self() else { preconditionFailure("plain trip sharing") }
        return value
    }

    /// Removes people who paid nothing and settled nothing. Later people move up, and every payer and settlement
    /// index moves with them. Fewer than two people leave a trip without sharing.
    public func removingMembers(at offsets: IndexSet) throws -> Self {
        let used = Set(payers.values).union(settlements.flatMap { $0.transfers.flatMap { [$0.from, $0.recipient] } })
        guard !offsets.isEmpty, offsets.allSatisfy({ $0 > 0 && $0 < members.count && !used.contains($0) }) else {
            throw DomainValidationError.invalidValue("trip member removal")
        }
        let shift = { (index: Int) in index - offsets.count(in: 0..<index) }
        let next = members.indices.filter { !offsets.contains($0) }.map { members[$0] }
        guard next.count >= 2 else { return try .init() }
        let moved = try settlements.map { settlement in
            NativeTripSettlement(
                day: settlement.day,
                transfers: try settlement.transfers.map {
                    try .init(from: shift($0.from), recipient: shift($0.recipient), amount: $0.amount)
                })
        }
        return try .init(members: next, payers: payers.mapValues(shift), settlements: moved)
    }

    /// True when the trip has two or more members, so it has a balance.
    public var isShared: Bool { members.count >= 2 }
}

/// The planned part of a trip budget for one category.
public struct NativeTripCategoryBudget: Hashable, Sendable {
    public let category: EntityID<VeyrandiCore.Category>
    /// Zero or more, at entry precision, in the trip budget currency.
    public let planned: Money

    public init(category: EntityID<VeyrandiCore.Category>, planned: Money) throws {
        guard !planned.isNegative else { throw DomainValidationError.invalidValue("trip category budget") }
        try planned.requireEntryPrecision()
        self.category = category
        self.planned = planned
    }
}

/// The optional parts of a trip: a travel currency, the sharing, and the budget plan by category.
public struct NativeTripExtras: Hashable, Sendable {
    /// A temporary currency of the trip. It does not change the reporting currency or other records (F-008).
    public let travelCurrency: Currency?
    public let sharing: NativeTripSharing
    /// At most one row for each category, in the entered order.
    public let categoryPlan: [NativeTripCategoryBudget]

    public init(
        travelCurrency: Currency? = nil, sharing: NativeTripSharing = .none,
        categoryPlan: [NativeTripCategoryBudget] = []
    ) {
        self.travelCurrency = travelCurrency
        self.sharing = sharing
        self.categoryPlan = categoryPlan
    }

    public static let none = Self()
}
