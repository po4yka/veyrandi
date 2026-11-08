import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeHoldingInclusionPrepared: Hashable, Sendable {
    public let holding: InvestmentHoldingPlan
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Prepares the choice to count a holding in net worth. Records, cost and cash stay as entered.
public enum NativeHoldingInclusionPreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        position: EntityID<AssetPosition>, included: Bool, read: FinancialEngineRead, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> NativeHoldingInclusionPrepared {
        guard let source = read.ledger.capital.holdings.first(where: { $0.position.id == position }),
            source.position.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        guard source.position.includedInNetWorth != included else {
            throw DomainValidationError.invalidValue("holding inclusion unchanged")
        }
        let old = source.position
        let holding = try InvestmentHoldingPlan(
            position: AssetPosition(
                id: old.id, metadata: old.metadata, asset: old.asset, account: old.account, basis: old.basis,
                includedInNetWorth: included, image: old.image),
            costCurrency: source.costCurrency, records: source.records)
        let space = read.basis.spaceID
        let values = [
            operationID.uuidString, old.id.rawValue.uuidString, String(old.metadata.revision.rawValue),
            String(included), space.rawValue.uuidString, read.basis.storeID.uuidString,
            String(read.basis.storeGeneration.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID, payloadDigest: digest,
                expectedRevisions: [
                    .init(
                        target: .assetPosition(.init(spaceID: space, id: old.id)), revision: old.metadata.revision)
                ]),
            operations: [.investmentHolding(holding)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(holding: holding, command: command, expectedBasis: read.basis)
    }
}
