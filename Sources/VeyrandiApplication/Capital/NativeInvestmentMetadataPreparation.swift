import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentMetadataInput: Hashable, Sendable {
    public let source: InvestmentAsset
    public let operationID: UUID
    public var name: String
    public var symbol: String
    public var unitName: String
    public var quantityPrecision: Int
    /// The age in days after which a manual price is marked stale.
    public var manualFreshnessDays: Int
    public init(source: InvestmentAsset) {
        self.source = source; operationID = UUID()
        name = source.asset.definition.name; symbol = source.asset.definition.symbol ?? ""
        unitName = source.asset.definition.unitName; quantityPrecision = source.asset.definition.quantityPrecision
        manualFreshnessDays = source.manualFreshnessDays
    }
}
public struct NativeInvestmentMetadataPrepared: Hashable, Sendable {
    public let original: InvestmentAsset
    public let owner: InvestmentAsset
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeInvestmentMetadataPreparation {
    public static func prepare(
        _ input: NativeInvestmentMetadataInput, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentMetadataPrepared {
        try input.source.asset.metadata.require(spaceID: read.basis.spaceID)
        guard input.source.asset.metadata.state.isActive, read.ledger.capital.assets.contains(input.source) else {
            throw DomainValidationError.conflict
        }
        let asset = Asset(
            id: input.source.asset.id, metadata: input.source.asset.metadata,
            definition: try .init(
                name: input.name, kind: input.source.asset.definition.kind,
                symbol: input.symbol.isEmpty ? nil : input.symbol, unitName: input.unitName,
                quantityPrecision: input.quantityPrecision))
        let owner = try InvestmentAsset(
            asset: asset, quotes: input.source.quotes, selectedQuote: input.source.selectedQuote,
            maximumAgeBySource: input.source.maximumAgeBySource, actions: input.source.actions,
            allocationTarget: input.source.allocationTarget, manualFreshnessDays: input.manualFreshnessDays)
        let expected = ExpectedLedgerRevision(
            target: .asset(.init(spaceID: read.basis.spaceID, id: asset.id)), revision: asset.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID, payloadDigest: digest(input, read: read, at: instant),
                expectedRevisions: [expected]),
            operations: [.investmentAsset(owner)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(original: input.source, owner: owner, command: command, expectedBasis: read.basis)
    }
}

extension NativeInvestmentMetadataPreparation {
    private static func digest(
        _ input: NativeInvestmentMetadataInput, read: FinancialEngineRead, at instant: Date
    ) throws -> String {
        let values = [
            input.operationID.uuidString, input.source.asset.id.rawValue.uuidString,
            String(input.source.asset.metadata.revision.rawValue), input.name, input.symbol, input.unitName,
            String(input.quantityPrecision), String(input.manualFreshnessDays), read.basis.spaceID.rawValue.uuidString,
            read.basis.storeID.uuidString,
            read.basis.principal.rawValue.uuidString, String(read.basis.storeGeneration.rawValue),
            String(read.basis.accessRevision.generation.rawValue), String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
