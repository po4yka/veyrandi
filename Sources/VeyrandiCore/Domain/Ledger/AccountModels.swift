import Foundation

public enum AccountType: String, Hashable, Sendable, CaseIterable {
    case bank, cash, savings, deposit, credit, investment
}

public struct AccountInclusionPolicy: Hashable, Sendable {
    /// `Account.init` rejects true for credit and investment accounts, so readers need no account type check.
    public let liquidFunding: Bool
    /// False keeps the account and its records out of the account total and net worth. It moves no money.
    public let inTotals: Bool

    public init(liquidFunding: Bool = false, inTotals: Bool = true) {
        self.liquidFunding = liquidFunding
        self.inTotals = inTotals
    }

    public static func standard(for type: AccountType) -> Self {
        .init(liquidFunding: [.bank, .cash, .savings].contains(type))
    }
}

public struct Account: Hashable, DomainEntity {
    public static let stableTag = "Account"
    public let id: EntityID<Account>
    public let metadata: RecordMetadata
    public let name: String
    public let type: AccountType
    public let inclusion: AccountInclusionPolicy
    /// The last day on which the account can pay, such as the expiry of a card. It moves no money.
    public let expiry: FinancialDate?

    public init(
        id: EntityID<Account> = .init(), metadata: RecordMetadata, name: String,
        type: AccountType, inclusion: AccountInclusionPolicy? = nil, expiry: FinancialDate? = nil
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("account name")
        }
        let inclusion = inclusion ?? .standard(for: type)
        guard !inclusion.liquidFunding || (type != .credit && type != .investment) else {
            throw DomainValidationError.invalidValue("account liquid funding")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.type = type
        self.inclusion = inclusion
        self.expiry = expiry
    }
}

public struct AccountUnit: Hashable, DomainEntity {
    public static let stableTag = "AccountUnit"
    public let id: EntityID<AccountUnit>
    public let metadata: RecordMetadata
    public let account: ScopedReference<Account>
    public let currency: Currency

    public init(
        id: EntityID<AccountUnit> = .init(), metadata: RecordMetadata,
        account: ScopedReference<Account>, currency: Currency
    ) throws {
        try account.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.account = account
        self.currency = currency
    }

    public static func validateUnique(_ units: [Self]) throws {
        guard Set(units.map(\.id)).count == units.count else { throw DomainValidationError.duplicateIdentity }
        var currencies: [ScopedReference<Account>: Set<String>] = [:]
        for unit in units {
            guard currencies[unit.account, default: []].insert(unit.currency.code).inserted else {
                throw DomainValidationError.duplicateIdentity
            }
        }
    }
}

public struct AccountOpening: Hashable, DomainEntity {
    public static let stableTag = "AccountOpening"
    public let id: EntityID<AccountOpening>
    public let metadata: RecordMetadata
    public let accountUnit: ScopedReference<AccountUnit>
    public let amount: Money
    public let date: FinancialDate

    public init(
        id: EntityID<AccountOpening> = .init(), metadata: RecordMetadata,
        unit: AccountUnit, amount: Money, date: FinancialDate
    ) throws {
        try unit.metadata.require(spaceID: metadata.spaceID)
        guard amount.currency == unit.currency else { throw DomainValidationError.currencyMismatch }
        try amount.requireEntryPrecision()
        self.id = id
        self.metadata = metadata
        self.accountUnit = .init(spaceID: metadata.spaceID, id: unit.id)
        self.amount = amount
        self.date = date
    }
}

public enum BalanceBasis: Hashable, Sendable {
    case anchored(Money)
    case unknownBeforeOpening
    case unavailableOpening
}

public enum LedgerBalance {
    public static func asOf(
        _ cutoff: FinancialDate, opening: AccountOpening, events: [LedgerEvent]
    ) throws -> BalanceBasis {
        guard Set(events.map(\.id)).count == events.count else { throw DomainValidationError.duplicateIdentity }
        if case .trashed = opening.metadata.state { return .unavailableOpening }
        guard cutoff >= opening.date else { return .unknownBeforeOpening }
        var amount = opening.amount
        for event in events {
            try event.metadata.require(spaceID: opening.metadata.spaceID)
            if case .trashed = event.metadata.state { continue }
            guard event.dates.financialDate >= opening.date,
                event.dates.financialDate <= cutoff
            else { continue }
            for movement in event.movements where movement.accountUnit == opening.accountUnit {
                amount = try amount.adding(movement.amount)
            }
        }
        return .anchored(amount)
    }
}
