import Foundation
import VeyrandiCore

struct LedgerWireAccount: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let type: String
    let liquid: Bool
    let inTotals: Bool
    let expiry: LedgerWireDay?
    init(_ value: Account) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
        type = value.type.rawValue; liquid = value.inclusion.liquidFunding
        inTotals = value.inclusion.inTotals
        expiry = value.expiry.map(LedgerWireDay.init)
    }
    func value() throws -> Account {
        guard let kind = AccountType(rawValue: type) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), name: name,
            type: kind, inclusion: .init(liquidFunding: liquid, inTotals: inTotals), expiry: expiry?.value())
    }
}

struct LedgerWireUnit: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let account: LedgerWireReference
    let currency: String
    init(_ value: AccountUnit) {
        id = value.id.rawValue; metadata = .init(value.metadata)
        account = .init(value.account); currency = value.currency.code
    }
    func value() throws -> AccountUnit {
        try .init(
            id: .init(id), metadata: metadata.value(), account: account.value(), currency: Currency(code: currency))
    }
}

struct LedgerWireOpening: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let unit: LedgerWireReference
    let amount: LedgerWireMoney
    let day: LedgerWireDay
    init(_ value: AccountOpening) {
        id = value.id.rawValue; metadata = .init(value.metadata); unit = .init(value.accountUnit)
        amount = .init(value.amount); day = .init(value.date)
    }
    func value(units: [UUID: AccountUnit]) throws -> AccountOpening {
        guard let target = units[unit.id], target.metadata.spaceID.rawValue == unit.space else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), metadata: metadata.value(), unit: target, amount: amount.value(), date: day.value())
    }
}

struct LedgerWireCategory: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let parent: LedgerWireReference?
    let applicability: String
    let icon: String
    let color: String
    init(_ value: VeyrandiCore.Category) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
        parent = value.parent.map(LedgerWireReference.init); applicability = value.applicability.rawValue
        icon = value.icon.rawValue; color = value.color.rawValue
    }
    func value() throws -> VeyrandiCore.Category {
        guard let kind = CategoryApplicability(rawValue: applicability), let icon = CategoryIcon(rawValue: icon),
            let color = CategoryColor(rawValue: color)
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), metadata: metadata.value(), name: name, parent: parent?.value(), applicability: kind,
            icon: icon, color: color)
    }
}

struct LedgerWireCounterparty: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let roles: [String]
    init(_ value: Counterparty) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
        roles = value.roles.map(\.rawValue).sorted()
    }
    func value() throws -> Counterparty {
        let decoded = try roles.map { value -> CounterpartyRole in
            guard let role = CounterpartyRole(rawValue: value) else { throw LedgerPersistenceError.invalidArchive }
            return role
        }
        guard Set(decoded).count == decoded.count else { throw LedgerPersistenceError.invalidArchive }
        return try .init(id: .init(id), metadata: metadata.value(), name: name, roles: Set(decoded))
    }
}
