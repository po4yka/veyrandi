public import Foundation
public import VeyrandiCore

public enum NativeReviewedCommandDisposition: Hashable, Sendable { case discarded, saved }

public struct NativeReviewedCommandAbandonment: Hashable, Sendable {
    public let read: FinancialEngineRead
    public let disposition: NativeReviewedCommandDisposition
    public init(read: FinancialEngineRead, disposition: NativeReviewedCommandDisposition) {
        self.read = read; self.disposition = disposition
    }
}

/// The native host serializes reviewed execution and cancellation with the actual ledger source.
public protocol NativeReviewedCommandExecutor: Sendable {
    func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async throws -> LedgerCommitAcceptance
    func abandon(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment
}
