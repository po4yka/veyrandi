import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeAccountTerms: Hashable, Sendable {
    public let name: String
    public let type: AccountType
    public let opening: Money
    public let date: FinancialDate
    public let expiry: FinancialDate?
    /// Use for plan funding: the account backs budget, goal and plan assignments. Nil keeps the current setting.
    /// Credit and investment accounts never fund.
    public let liquidFunding: Bool?

    public init(
        name: String, type: AccountType, opening: Money, date: FinancialDate, expiry: FinancialDate? = nil,
        liquidFunding: Bool? = nil
    ) {
        self.liquidFunding = liquidFunding
        self.name = name
        self.type = type
        self.opening = opening
        self.date = date
        self.expiry = expiry
    }
}

/// Stable setup identities survive a retry. The app supplies the instant and the parsed exact opening.
public struct NativeAccountSetup: Hashable, Sendable {
    public let operationID: UUID
    public let accountID: EntityID<Account>
    public let unitID: EntityID<AccountUnit>
    public let openingID: EntityID<AccountOpening>

    public init(operationID: UUID = UUID()) {
        self.operationID = operationID
        accountID = .init()
        unitID = .init()
        openingID = .init()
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
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        return try LedgerCommand(
            identity: CommandIdentity(operationID: operationID, payloadDigest: digest),
            operations: [.account(account), .unit(unit), .opening(anchor)], authorDeviceID: deviceID)
    }
}
