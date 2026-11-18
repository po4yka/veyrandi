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
    /// Settles a command whose review is lost, when only the pointer of its form is left. The receipt is checked
    /// under the store lock: an accepted command is `.saved`; a command with no receipt gets a durable
    /// cancellation, so it can never run, and is `.discarded`. Each other state throws.
    func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment
}

extension NativeReviewedCommandExecutor {
    /// A host without this check keeps the refusal.
    public func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment { throw DomainValidationError.conflict }
}
