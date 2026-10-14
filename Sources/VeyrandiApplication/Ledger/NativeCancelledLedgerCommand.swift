public import Foundation
public import VeyrandiCore

/// Immutable local cancellation evidence. Imported copies never enter an active cancellation store.
public struct NativeCancelledLedgerCommand: Hashable, Sendable {
    public let operationID: UUID
    public let payloadDigest: String
    public let basis: CalculationReadBasis
    public let cancelledAt: Date
    public init(operationID: UUID, payloadDigest: String, basis: CalculationReadBasis, cancelledAt: Date) throws {
        _ = try CommandIdentity(operationID: operationID, payloadDigest: payloadDigest)
        guard cancelledAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("local cancellation time")
        }
        self.operationID = operationID; self.payloadDigest = payloadDigest
        self.basis = basis; self.cancelledAt = cancelledAt
    }
}

public protocol NativeCancelledLedgerCommandReading: Sendable {
    func cancelledCommands(spaceID: SpaceID) async throws -> [NativeCancelledLedgerCommand]
}
