import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentReversalPrepared: Hashable, Sendable {
    public let review: ReviewedInvestmentReversal
    public let asset: InvestmentAsset
    /// The reviewed trade as the accepted read holds it.
    public let trade: Trade
    public let projection: InvestmentReversalProjection
    public let quantityBefore: ExactDecimal?
    public let quantityAfter: ExactDecimal?
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let preparedAt: Date
}

/// Prepares one reviewed trade reversal. A successful dry run is not execution authority.
public enum NativeInvestmentReversalPreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        position: EntityID<AssetPosition>, trade: EntityID<Trade>, reason: String, read: FinancialEngineRead,
        deviceID: UUID, operationID: UUID, at instant: Date, cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws -> NativeInvestmentReversalPrepared {
        guard let source = read.ledger.capital.holdings.first(where: { $0.position.id == position }) else {
            throw DomainValidationError.investmentTradeUnavailable
        }
        let review = try ReviewedInvestmentReversal(
            basis: read.basis, source: source, trade: trade, reason: reason, cutoff: cutoff,
            timeZoneIdentifier: timeZoneIdentifier)
        try review.requireCurrentDay(at: instant)
        let projection = try InvestmentReversalProjection.evaluate(review, read: read, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID,
                payloadDigest: digest(review, deviceID: deviceID, operationID: operationID, at: instant),
                expectedRevisions: expectedRevisions(review, event: projection.event)),
            operations: [.reviewedInvestmentReversal(review)], authorDeviceID: deviceID, detailedHistory: true,
            reason: review.reason)
        _ = try read.ledger.applying(command, at: instant)
        return try prepared(review, projection: projection, command: command, read: read, at: instant)
    }

    /// Reconstructs display facts from the exact retained intent while its source is still current.
    public static func retained(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentReversalPrepared {
        guard retained.basis == read.basis, retained.command.operations.count == 1,
            case .reviewedInvestmentReversal(let review) = retained.command.operations[0]
        else { throw DomainValidationError.conflict }
        let projection = try InvestmentReversalProjection.evaluate(review, read: read, at: retained.preparedAt)
        guard retained.command.identity.expectedRevisions == expectedRevisions(review, event: projection.event)
        else { throw DomainValidationError.conflict }
        return try prepared(
            review, projection: projection, command: retained.command, read: read, at: retained.preparedAt)
    }
}

extension NativeInvestmentReversalPreparation {
    private static func prepared(
        _ review: ReviewedInvestmentReversal, projection: InvestmentReversalProjection, command: LedgerCommand,
        read: FinancialEngineRead, at instant: Date
    ) throws -> NativeInvestmentReversalPrepared {
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id })
        else { throw DomainValidationError.missingReference("investment asset") }
        return .init(
            review: review, asset: asset, trade: projection.trade, projection: projection,
            quantityBefore: projection.before.holding.value?.quantity,
            quantityAfter: projection.after.holding.value?.quantity, command: command, expectedBasis: read.basis,
            preparedAt: instant)
    }
    private static func expectedRevisions(
        _ review: ReviewedInvestmentReversal, event: LedgerEvent
    ) -> [ExpectedLedgerRevision] {
        let space = review.basis.spaceID
        return [
            .init(
                target: .assetPosition(.init(spaceID: space, id: review.source.position.id)),
                revision: review.source.position.metadata.revision),
            .init(target: .event(.init(spaceID: space, id: event.id)), revision: event.metadata.revision),
        ]
    }
    private static func digest(
        _ review: ReviewedInvestmentReversal, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> String {
        let basis = review.basis
        let values = [
            operationID.uuidString, review.source.position.id.rawValue.uuidString,
            String(review.source.position.metadata.revision.rawValue), review.trade.rawValue.uuidString,
            review.reason, String(describing: review.cutoff), review.timeZoneIdentifier,
            basis.spaceID.rawValue.uuidString, basis.storeID.uuidString, basis.principal.rawValue.uuidString,
            String(basis.storeGeneration.rawValue), String(basis.accessRevision.generation.rawValue),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
