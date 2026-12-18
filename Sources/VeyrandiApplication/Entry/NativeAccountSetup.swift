public import Foundation
public import VeyrandiCore

public struct NativeAccountTerms: Hashable, Sendable {
    public let name: String
    public let type: AccountType
    public let opening: Money
    public let date: FinancialDate
    public let expiry: FinancialDate?
    public let liquidFunding: Bool?
    public let starter: [NativeStarterCategory: String]

    public init(
        name: String, type: AccountType, opening: Money, date: FinancialDate, expiry: FinancialDate? = nil,
        liquidFunding: Bool? = nil, starter: [NativeStarterCategory: String] = [:]
    ) {
        self.liquidFunding = liquidFunding
        self.starter = starter
        self.name = name
        self.type = type
        self.opening = opening
        self.date = date
        self.expiry = expiry
    }
}

public enum NativeStarterCategory: CaseIterable, Hashable, Sendable {
    case groceries, eating, transport, housing, health, subscriptions, salary

    public var applicability: CategoryApplicability { self == .salary ? .income : .expense }

    public var icon: CategoryIcon {
        switch self {
        case .groceries: .shoppingBasket
        case .eating: .utensils
        case .transport: .bus
        case .housing: .house
        case .health: .heartPulse
        case .subscriptions: .calendarSync
        case .salary: .receiptText
        }
    }

    public var color: CategoryColor {
        switch self {
        case .groceries: .groceries
        case .eating: .eating
        case .transport: .transport
        case .housing: .housing
        case .health: .health
        case .subscriptions: .subscriptions
        case .salary: .travel
        }
    }
}

public struct NativeAccountSetup: Hashable, Sendable {
    public let operationID: UUID
    public let accountID: EntityID<Account>
    public let unitID: EntityID<AccountUnit>
    public let openingID: EntityID<AccountOpening>
    public let starterIDs: [NativeStarterCategory: EntityID<VeyrandiCore.Category>]

    public init(operationID: UUID = UUID()) {
        self.operationID = operationID
        accountID = .init()
        unitID = .init()
        openingID = .init()
        starterIDs = Dictionary(uniqueKeysWithValues: NativeStarterCategory.allCases.map { ($0, .init()) })
    }

    public func command(
        _ terms: NativeAccountTerms, spaceID: SpaceID, deviceID: UUID, instant: Date
    ) throws -> LedgerCommand {
        let name = terms.name, type = terms.type, opening = terms.opening, date = terms.date
        try opening.requireEntryPrecision()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let account = try Account(id: accountID, metadata: metadata, name: name, type: type, expiry: terms.expiry)
        let unit = try AccountUnit(
            id: unitID, metadata: metadata, account: .init(spaceID: spaceID, id: account.id),
            currency: opening.currency)
        let anchor = try AccountOpening(id: openingID, metadata: metadata, unit: unit, amount: opening, date: date)
        let payload = [
            spaceID.rawValue.uuidString, accountID.rawValue.uuidString, unitID.rawValue.uuidString,
            openingID.rawValue.uuidString, name, type.rawValue, opening.currency.code,
            opening.amount.canonicalString, String(date.year), String(date.month), String(date.day),
            String(instant.timeIntervalSinceReferenceDate), deviceID.uuidString,
            terms.expiry.map { "\($0.year)-\($0.month)-\($0.day)" } ?? "",
        ]
        let categories: [VeyrandiCore.Category] = try NativeStarterCategory.allCases.compactMap { kind in
            guard let name = terms.starter[kind], let id = starterIDs[kind] else { return nil }
            return try VeyrandiCore.Category(
                id: id, metadata: metadata, name: name, applicability: kind.applicability, icon: kind.icon,
                color: kind.color)
        }
        let digest = try CommandFingerprint.digest(
            payload + categories.flatMap { [$0.id.rawValue.uuidString, $0.name] })
        return try LedgerCommand(
            identity: CommandIdentity(operationID: operationID, payloadDigest: digest),
            operations: [.account(account), .unit(unit), .opening(anchor)] + categories.map { .category($0) },
            authorDeviceID: deviceID)
    }
}
