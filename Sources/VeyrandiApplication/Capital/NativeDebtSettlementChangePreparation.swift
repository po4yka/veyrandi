import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeDebtSettlementChangePrepared: Hashable, Sendable {
    public let review: ReviewedDebtSettlementChange
    public let projection: DebtSettlementChangeProjection
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Prepares one reviewed waiver or reversal. A successful dry run is not execution authority.
public enum NativeDebtSettlementChangePreparation {
    public struct Context: Sendable {
        public let read: FinancialEngineRead
        public let deviceID: UUID
        public let operationID: UUID
        public let instant: Date
        public let cutoff: FinancialDate
        public let timeZoneIdentifier: String
        public init(
            read: FinancialEngineRead, deviceID: UUID, operationID: UUID, instant: Date, cutoff: FinancialDate,
            timeZoneIdentifier: String
        ) {
            self.read = read; self.deviceID = deviceID; self.operationID = operationID
            self.instant = instant; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        }
    }

    // swiftlint:disable:next function_parameter_count
    public static func waiver(
        debt: EntityID<Debt>, settlementID: EntityID<DebtSettlement>, principal: Money, interest: Money, fees: Money,
        date: FinancialDate, reason: String, context: Context
    ) throws -> NativeDebtSettlementChangePrepared {
        let source = try current(debt, read: context.read)
        let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        let settlement = try DebtSettlement(
            id: settlementID, metadata: RecordMetadata(spaceID: context.read.basis.spaceID, createdAt: context.instant),
            debt: .init(spaceID: context.read.basis.spaceID, id: debt), kind: .waiver,
            amounts: .init(principal: principal, interest: interest, fees: fees))
        return try prepare(
            source: source, change: .waiver(.init(settlement, date: date, reason: trimmed)), reason: trimmed,
            context: context)
    }

    public static func reversal(
        debt: EntityID<Debt>, settlement: EntityID<DebtSettlement>, reason: String, context: Context
    ) throws -> NativeDebtSettlementChangePrepared {
        try prepare(
            source: current(debt, read: context.read), change: .reversal(settlement), reason: reason, context: context)
    }

    private static func current(_ debt: EntityID<Debt>, read: FinancialEngineRead) throws -> DebtPlan {
        guard let source = read.ledger.capital.debts.first(where: { $0.debt.id == debt }),
            source.debt.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        return source
    }

    private static func prepare(
        source: DebtPlan, change: DebtSettlementChange, reason: String, context: Context
    ) throws -> NativeDebtSettlementChangePrepared {
        let review = try ReviewedDebtSettlementChange(
            basis: context.read.basis, source: source, change: change, reason: reason, cutoff: context.cutoff,
            timeZoneIdentifier: context.timeZoneIdentifier)
        try review.requireCurrentDay(at: context.instant)
        let projection = try DebtSettlementChangeProjection.evaluate(review, read: context.read, at: context.instant)
        let values = [
            source.debt.id.rawValue.uuidString, String(source.debt.metadata.revision.rawValue),
            context.operationID.uuidString, String(describing: change), review.reason,
            String(describing: context.cutoff), review.timeZoneIdentifier, context.deviceID.uuidString,
            String(context.instant.timeIntervalSinceReferenceDate),
        ]
        let command = try LedgerCommand(
            identity: .init(
                operationID: context.operationID,
                payloadDigest: SHA256.hash(data: try JSONEncoder().encode(values))
                    .map { String(format: "%02x", $0) }.joined(),
                expectedRevisions: review.expectedRevisions(projection.event)),
            operations: [.reviewedDebtSettlementChange(review)], authorDeviceID: context.deviceID,
            detailedHistory: true, reason: review.reason)
        _ = try context.read.ledger.applying(command, at: context.instant)
        return .init(review: review, projection: projection, command: command, expectedBasis: context.read.basis)
    }
}
