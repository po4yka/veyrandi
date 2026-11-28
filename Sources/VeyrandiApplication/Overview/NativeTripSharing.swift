public import Foundation
public import VeyrandiCore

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

public struct NativeTripSettlement: Hashable, Sendable {
    public let day: FinancialDate
    public let transfers: [NativeTripTransfer]

    public init(day: FinancialDate, transfers: [NativeTripTransfer]) {
        self.day = day
        self.transfers = transfers
    }
}

public struct NativeTripSharing: Hashable, Sendable {
    public let members: [String]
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
        do {
            return try Self()
        } catch {
            preconditionFailure("plain trip sharing: \(error)")
        }
    }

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

    public var isShared: Bool { members.count >= 2 }
}

public struct NativeTripCategoryBudget: Hashable, Sendable {
    public let category: EntityID<VeyrandiCore.Category>
    public let planned: Money

    public init(category: EntityID<VeyrandiCore.Category>, planned: Money) throws {
        guard !planned.isNegative else { throw DomainValidationError.invalidValue("trip category budget") }
        try planned.requireEntryPrecision()
        self.category = category
        self.planned = planned
    }
}

public struct NativeTripExtras: Hashable, Sendable {
    public let travelCurrency: Currency?
    public let sharing: NativeTripSharing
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
