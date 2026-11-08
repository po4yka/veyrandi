import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeActionReversalPrepared: Hashable, Sendable {
    public let review: ReviewedInvestmentActionReversal
    public let asset: InvestmentAsset
    public let projection: InvestmentActionReversalProjection
    public let quantityBefore: ExactDecimal?
    public let quantityAfter: ExactDecimal?
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let preparedAt: Date
}

/// Prepares one reviewed corporate action reversal. A successful dry run is not execution authority.
public enum NativeActionReversalPreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        position: EntityID<AssetPosition>, action: EntityID<CorporateAction>, reason: String,
        read: FinancialEngineRead, deviceID: UUID, operationID: UUID, at instant: Date, cutoff: FinancialDate,
        timeZoneIdentifier: String
    ) throws -> NativeActionReversalPrepared {
        guard let source = read.ledger.capital.holdings.first(where: { $0.position.id == position }) else {
            throw DomainValidationError.investmentActionUnavailable
        }
        let review = try ReviewedInvestmentActionReversal(
            basis: read.basis, source: source, action: action, reason: reason, cutoff: cutoff,
            timeZoneIdentifier: timeZoneIdentifier)
        try review.requireCurrentDay(at: instant)
        let projection = try InvestmentActionReversalProjection.evaluate(review, read: read, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID,
                payloadDigest: digest(review, deviceID: deviceID, operationID: operationID, at: instant),
                expectedRevisions: try expectedRevisions(review, read: read, event: projection.event)),
            operations: [.reviewedInvestmentActionReversal(review)], authorDeviceID: deviceID,
            detailedHistory: true, reason: review.reason)
        _ = try read.ledger.applying(command, at: instant)
        return try prepared(review, projection: projection, command: command, read: read, at: instant)
    }

    /// Reconstructs display facts from the exact retained intent while its source is still current.
    public static func retained(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeActionReversalPrepared {
        guard retained.basis == read.basis, retained.command.operations.count == 1,
            case .reviewedInvestmentActionReversal(let review) = retained.command.operations[0]
        else { throw DomainValidationError.conflict }
        let projection = try InvestmentActionReversalProjection.evaluate(review, read: read, at: retained.preparedAt)
        guard
            retained.command.identity.expectedRevisions
                == (try expectedRevisions(review, read: read, event: projection.event))
        else { throw DomainValidationError.conflict }
        return try prepared(
            review, projection: projection, command: retained.command, read: read, at: retained.preparedAt)
    }
}

extension NativeActionReversalPreparation {
    private static func asset(_ review: ReviewedInvestmentActionReversal, read: FinancialEngineRead) throws
        -> InvestmentAsset
    {
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id })
        else { throw DomainValidationError.missingReference("investment asset") }
        return asset
    }
    private static func prepared(
        _ review: ReviewedInvestmentActionReversal, projection: InvestmentActionReversalProjection,
        command: LedgerCommand, read: FinancialEngineRead, at instant: Date
    ) throws -> NativeActionReversalPrepared {
        .init(
            review: review, asset: try asset(review, read: read), projection: projection,
            quantityBefore: projection.before.holding.value?.quantity,
            quantityAfter: projection.after.holding.value?.quantity, command: command, expectedBasis: read.basis,
            preparedAt: instant)
    }
    private static func expectedRevisions(
        _ review: ReviewedInvestmentActionReversal, read: FinancialEngineRead, event: LedgerEvent?
    ) throws -> [ExpectedLedgerRevision] {
        let space = review.basis.spaceID
        let asset = try asset(review, read: read).asset
        return [
            .init(
                target: .assetPosition(.init(spaceID: space, id: review.source.position.id)),
                revision: review.source.position.metadata.revision),
            .init(target: .asset(.init(spaceID: space, id: asset.id)), revision: asset.metadata.revision),
        ]
            + (event.map { [.init(target: .event(.init(spaceID: space, id: $0.id)), revision: $0.metadata.revision)] }
                ?? [])
    }
    private static func digest(
        _ review: ReviewedInvestmentActionReversal, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> String {
        let basis = review.basis
        let values = [
            operationID.uuidString, review.source.position.id.rawValue.uuidString,
            String(review.source.position.metadata.revision.rawValue), review.action.rawValue.uuidString,
            review.reason, String(describing: review.cutoff), review.timeZoneIdentifier,
            basis.spaceID.rawValue.uuidString, basis.storeID.uuidString, basis.principal.rawValue.uuidString,
            String(basis.storeGeneration.rawValue), String(basis.accessRevision.generation.rawValue),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
