import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeQuoteSelectionPrepared: Hashable, Sendable {
    public let owner: InvestmentAsset
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Prepares the choice of the price that values every holding of an asset. Every price stays in history.
public enum NativeQuoteSelectionPreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        asset: EntityID<Asset>, quote: EntityID<PriceObservation>, read: FinancialEngineRead, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> NativeQuoteSelectionPrepared {
        guard let source = read.ledger.capital.assets.first(where: { $0.asset.id == asset }),
            source.asset.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        guard source.quotes.contains(where: { $0.id == quote && $0.metadata.state.hasFinancialEffect }),
            source.selectedQuote?.id != quote
        else { throw DomainValidationError.invalidValue("investment price selection") }
        let space = read.basis.spaceID
        let owner = try InvestmentAsset(
            asset: source.asset, quotes: source.quotes, selectedQuote: .init(spaceID: space, id: quote),
            maximumAgeBySource: source.maximumAgeBySource, actions: source.actions,
            allocationTarget: source.allocationTarget,
            manualFreshnessDays: source.manualFreshnessDays)
        let values = [
            operationID.uuidString, asset.rawValue.uuidString, String(source.asset.metadata.revision.rawValue),
            quote.rawValue.uuidString, space.rawValue.uuidString, read.basis.storeID.uuidString,
            String(read.basis.storeGeneration.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID, payloadDigest: digest,
                expectedRevisions: [
                    .init(target: .asset(.init(spaceID: space, id: asset)), revision: source.asset.metadata.revision)
                ]),
            operations: [.investmentAsset(owner)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(owner: owner, command: command, expectedBasis: read.basis)
    }
}
