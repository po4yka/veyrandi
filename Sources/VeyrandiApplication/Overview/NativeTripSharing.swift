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

    /// True when the trip has two or more members, so it has a balance.
    public var isShared: Bool { members.count >= 2 }
}

/// The optional parts of a trip: a travel currency and the sharing.
public struct NativeTripExtras: Hashable, Sendable {
    /// A temporary currency of the trip. It does not change the reporting currency or other records (F-008).
    public let travelCurrency: Currency?
    public let sharing: NativeTripSharing

    public init(travelCurrency: Currency? = nil, sharing: NativeTripSharing = .none) {
        self.travelCurrency = travelCurrency
        self.sharing = sharing
    }

    public static let none = Self()
}
