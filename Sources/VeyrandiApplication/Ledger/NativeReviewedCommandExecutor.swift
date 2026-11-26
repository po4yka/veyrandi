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

public protocol NativeReviewedCommandExecutor: Sendable {
    func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async throws -> LedgerCommitAcceptance
    func abandon(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment
    func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment
}

extension NativeReviewedCommandExecutor {
    public func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment { throw DomainValidationError.conflict }
}
