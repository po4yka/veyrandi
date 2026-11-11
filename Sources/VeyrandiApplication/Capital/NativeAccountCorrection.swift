import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeAccountCorrectionSource: Hashable, Sendable {
    public let account: Account
    public let opening: AccountOpening
    public let read: FinancialEngineRead
    public init(account: Account, opening: AccountOpening, read: FinancialEngineRead) {
        self.account = account; self.opening = opening; self.read = read
    }
}

public struct NativeAccountCorrection: Hashable, Sendable {
    public let operationID: UUID
    public init(operationID: UUID = UUID()) { self.operationID = operationID }

    public func prepare(
        source: NativeAccountCorrectionSource, terms: NativeAccountTerms, deviceID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let book = source.read.ledger
        try source.account.metadata.require(spaceID: book.spaceID)
        try source.opening.metadata.require(spaceID: book.spaceID)
        guard book.accounts.contains(source.account), book.openings.contains(source.opening),
            source.account.metadata.state.isActive, source.opening.metadata.state.isActive,
            let unit = book.units.first(where: { $0.id == source.opening.accountUnit.id }),
            unit.account.id == source.account.id, unit.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        try terms.opening.require(currency: unit.currency)
        let account = try Account(
            id: source.account.id,
            metadata: .init(spaceID: book.spaceID, createdAt: source.account.metadata.createdAt, updatedAt: instant),
            name: terms.name, type: terms.type,
            inclusion: .init(
                liquidFunding: fundingChoice(source: source.account, terms: terms),
                inTotals: source.account.inclusion.inTotals),
            expiry: terms.expiry)
        let opening = try AccountOpening(
            id: source.opening.id,
            metadata: .init(spaceID: book.spaceID, createdAt: source.opening.metadata.createdAt, updatedAt: instant),
            unit: unit, amount: terms.opening, date: terms.date)
        let digest = try payload(source: source, terms: terms, deviceID: deviceID, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID, payloadDigest: digest,
                expectedRevisions: [
                    .init(
                        target: .account(.init(spaceID: book.spaceID, id: account.id)),
                        revision: source.account.metadata.revision),
                    .init(
                        target: .opening(.init(spaceID: book.spaceID, id: opening.id)),
                        revision: source.opening.metadata.revision),
                ]), operations: [.account(account), .opening(opening)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }

    /// The Use for plan funding choice; a changed type starts from the standard choice of that type. Credit and
    /// investment accounts never fund.
    private func fundingChoice(source: Account, terms: NativeAccountTerms) -> Bool {
        guard terms.type != .credit, terms.type != .investment else { return false }
        if terms.type != source.type {
            return AccountInclusionPolicy.standard(for: terms.type).liquidFunding && terms.liquidFunding != false
        }
        return terms.liquidFunding ?? source.inclusion.liquidFunding
    }

    private func payload(
        source: NativeAccountCorrectionSource, terms: NativeAccountTerms, deviceID: UUID, at instant: Date
    ) throws -> String {
        let fields = [
            source.account.id.rawValue.uuidString, source.opening.id.rawValue.uuidString,
            source.read.ledger.spaceID.rawValue.uuidString, terms.name, terms.type.rawValue,
            terms.opening.amount.canonicalString, terms.opening.currency.code,
            String(terms.date.year), String(terms.date.month), String(terms.date.day),
            terms.expiry.map { "\($0.year)-\($0.month)-\($0.day)" } ?? "",
            terms.liquidFunding.map { $0 ? "funding" : "no funding" } ?? "",
            String(source.account.metadata.revision.rawValue), String(source.opening.metadata.revision.rawValue),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(fields)).map { String(format: "%02x", $0) }.joined()
    }
}
