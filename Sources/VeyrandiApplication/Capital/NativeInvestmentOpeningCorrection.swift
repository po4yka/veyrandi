import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentOpeningCorrectionInput: Hashable, Sendable {
    public let source: InvestmentHoldingPlan
    public let operationID: UUID
    public let openingLotID: EntityID<CostLot>
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public var date: FinancialDate
    public var currency: Currency
    public var account: ScopedReference<Account>?
    public var costPolicy: CostBasisPolicy
    public init(source: InvestmentHoldingPlan, cutoff: FinancialDate, timeZoneIdentifier: String) {
        self.source = source; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        operationID = UUID(); openingLotID = source.records.lots.first?.id ?? .init()
        date = source.position.basis.asOf; currency = source.costCurrency; account = source.position.account
        costPolicy = source.position.basis.costPolicy
    }
}
public struct NativeInvestmentOpeningPrepared: Hashable, Sendable {
    public let asset: InvestmentAsset
    public let account: Account?
    public let review: ReviewedInvestmentOpening
    public let projection: InvestmentOpeningProjection
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeInvestmentOpeningPreparation {
    public static func prepare(
        _ input: NativeInvestmentOpeningCorrectionInput, opening: NativeInvestmentOpening,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentOpeningPrepared {
        try input.source.position.metadata.require(spaceID: read.basis.spaceID)
        let review = try ReviewedInvestmentOpening(
            basis: read.basis, source: input.source,
            opening: .init(
                quantity: opening.quantity, ownership: opening.ownership, cost: opening.cost,
                asOf: input.date, costPolicy: input.costPolicy),
            costCurrency: input.currency, account: input.account, openingLotID: input.openingLotID,
            cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier)
        let projection = try InvestmentOpeningProjection.evaluate(review, read: read, at: instant)
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: read.basis.spaceID, id: input.source.position.id)),
            revision: input.source.position.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID, payloadDigest: digest(input, opening: opening, read: read, at: instant),
                expectedRevisions: [expected]),
            operations: [.reviewedInvestmentOpening(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == input.source.position.asset.id })
        else {
            throw DomainValidationError.missingReference("investment asset")
        }
        return .init(
            asset: asset,
            account: input.account.flatMap { reference in read.ledger.accounts.first { $0.id == reference.id } },
            review: review, projection: projection, command: command, expectedBasis: read.basis)
    }
}

extension NativeInvestmentOpeningPreparation {
    private static func digest(
        _ input: NativeInvestmentOpeningCorrectionInput, opening: NativeInvestmentOpening,
        read: FinancialEngineRead, at instant: Date
    ) throws -> String {
        let values = [
            input.operationID.uuidString, input.source.position.id.rawValue.uuidString,
            String(input.source.position.metadata.revision.rawValue), input.openingLotID.rawValue.uuidString,
            opening.quantity.canonicalString, opening.ownership.canonicalString,
            opening.cost?.amount.canonicalString ?? "unknown", input.currency.code, input.costPolicy.rawValue,
            input.account?.id.rawValue.uuidString ?? "", String(describing: input.date),
            String(describing: input.cutoff),
            input.timeZoneIdentifier, read.basis.spaceID.rawValue.uuidString, read.basis.storeID.uuidString,
            read.basis.principal.rawValue.uuidString, String(read.basis.storeGeneration.rawValue),
            String(read.basis.accessRevision.generation.rawValue), String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
