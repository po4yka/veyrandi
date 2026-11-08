import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let operationID: UUID
    public let assetID: EntityID<Asset>
    public let positionID: EntityID<AssetPosition>
    public let openingLotID: EntityID<CostLot>
    public var name = ""
    public var symbol = ""
    public var unitName = ""
    public var kind: AssetKind = .share
    public var quantityPrecision = 2
    public var currency: Currency?
    public var account: ScopedReference<Account>?
    public var included = true
    public var date: FinancialDate
    public let cutoff: FinancialDate
    public init(spaceID: SpaceID, cutoff: FinancialDate) {
        self.spaceID = spaceID
        operationID = UUID(); assetID = .init(); positionID = .init(); openingLotID = .init(); self.date = cutoff
        self.cutoff = cutoff
    }
}
public struct NativeInvestmentOpening: Hashable, Sendable {
    public let quantity: ExactDecimal
    public let ownership: ExactDecimal
    public let cost: Money?
    public init(quantity: ExactDecimal, ownershipPercent: ExactDecimal, cost: Money?) throws {
        self.quantity = quantity
        ownership = try ownershipPercent.scaledByPowerOfTen(-2)
        self.cost = cost
    }
}
public struct NativeInvestmentPrepared: Hashable, Sendable {
    public let asset: InvestmentAsset
    public let holding: InvestmentHoldingPlan
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeInvestmentPreparation {
    public static func prepare(
        _ input: NativeInvestmentInput, opening: NativeInvestmentOpening,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentPrepared {
        guard input.spaceID == read.basis.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency else {
            throw DomainValidationError.invalidState("investment currency required")
        }
        guard input.date <= input.cutoff else { throw DomainValidationError.outOfRange("future investment anchor") }
        if let reference = input.account {
            try reference.require(spaceID: read.basis.spaceID)
            guard read.ledger.accounts.contains(where: { $0.id == reference.id && $0.metadata.state.isActive }) else {
                throw DomainValidationError.invalidState("investment account unavailable")
            }
        }
        if let cost = opening.cost { try cost.require(currency: currency) }
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: instant)
        let asset = try Asset(
            id: input.assetID, metadata: metadata,
            definition: .init(
                name: input.name, kind: input.kind, symbol: input.symbol.isEmpty ? nil : input.symbol,
                unitName: input.unitName, quantityPrecision: input.quantityPrecision))
        let position = try AssetPosition(
            id: input.positionID, metadata: metadata, asset: .init(spaceID: read.basis.spaceID, id: input.assetID),
            account: input.account,
            basis: .init(
                quantity: opening.quantity, ownership: opening.ownership, cost: opening.cost,
                asOf: input.date, costPolicy: .fifo),
            includedInNetWorth: input.included)
        let lots = try openingLots(input, opening: opening, metadata: metadata)
        let owner = try InvestmentAsset(asset: asset)
        let plan = try InvestmentHoldingPlan(position: position, costCurrency: currency, records: .init(lots: lots))
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, opening: opening, read: read, deviceID: deviceID, at: instant)),
            operations: [.investmentAsset(owner), .investmentHolding(plan)], authorDeviceID: deviceID,
            detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(asset: owner, holding: plan, command: command, expectedBasis: read.basis)
    }
}

extension NativeInvestmentPreparation {
    private static func openingLots(
        _ input: NativeInvestmentInput, opening: NativeInvestmentOpening, metadata: RecordMetadata
    ) throws -> [CostLot] {
        guard opening.quantity.isPositive else { return [] }
        let lot = try CostLot(
            id: input.openingLotID, metadata: metadata,
            position: .init(spaceID: metadata.spaceID, id: input.positionID),
            basis: .init(acquired: input.date, quantity: opening.quantity, cost: opening.cost))
        return [lot]
    }

    private static func digest(
        _ input: NativeInvestmentInput, opening: NativeInvestmentOpening, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> String {
        let values = [
            input.operationID.uuidString, input.assetID.rawValue.uuidString, input.positionID.rawValue.uuidString,
            input.openingLotID.rawValue.uuidString, input.name, input.symbol, input.unitName, input.kind.rawValue,
            String(input.quantityPrecision), input.currency?.code ?? "", input.account?.id.rawValue.uuidString ?? "",
            String(describing: input.date), opening.quantity.canonicalString, opening.ownership.canonicalString,
            opening.cost?.amount.canonicalString ?? "unknown", read.basis.spaceID.rawValue.uuidString,
            read.basis.storeID.uuidString, read.basis.principal.rawValue.uuidString,
            String(read.basis.storeGeneration.rawValue), String(read.basis.accessRevision.generation.rawValue),
            deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
