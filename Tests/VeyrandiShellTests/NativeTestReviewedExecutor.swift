import Foundation
import VeyrandiApplication
import VeyrandiCore

/// UI-only acceptance/failure seam. Actual cross-store cancellation and races use the real Persistence executor.
actor NativeTestReviewedExecutor: NativeReviewedCommandExecutor {
    private let repository: any LedgerRepository
    private let reviews: NativeTestReviewStore
    private var cancelled: [UUID: (String, CalculationReadBasis)] = [:]
    init(repository: any LedgerRepository, reviews: NativeTestReviewStore) {
        self.repository = repository; self.reviews = reviews
    }
    func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async throws -> LedgerCommitAcceptance {
        guard cancelled[review.operationID] == nil else { throw DomainValidationError.conflict }
        return try await repository.commit(review.command, expectedBasis: review.basis, at: instant)
    }
    func abandon(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment {
        try await settle(operationID, payloadDigest, expectedBasis, lostReview: false)
    }
    func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment {
        try await settle(operationID, payloadDigest, expectedBasis, lostReview: true)
    }
    private func settle(
        _ operationID: UUID, _ payloadDigest: String, _ expectedBasis: CalculationReadBasis, lostReview: Bool
    ) async throws -> NativeReviewedCommandAbandonment {
        let current = try await repository.read(spaceID: expectedBasis.spaceID)
        // As the real executor: a review of another store or person can only be removed.
        if current.basis.spaceID == expectedBasis.spaceID,
            current.basis.storeID != expectedBasis.storeID || current.basis.principal != expectedBasis.principal
        {
            let review = try await reviews.lookup(operationID: operationID, spaceID: expectedBasis.spaceID)
            guard review != nil || lostReview else { throw DomainValidationError.conflict }
            if let review {
                guard review.command.identity.payloadDigest == payloadDigest, review.basis == expectedBasis else {
                    throw DomainValidationError.conflict
                }
                try await reviews.discardForUITest(review, current: current)
            }
            return .init(read: current, disposition: .discarded)
        }
        guard current.basis.spaceID == expectedBasis.spaceID, current.basis.storeID == expectedBasis.storeID,
            current.basis.principal == expectedBasis.principal,
            current.basis.accessRevision == expectedBasis.accessRevision
        else { throw DomainValidationError.conflict }
        if let saved = current.ledger.journal.first(where: { $0.command.identity.operationID == operationID }) {
            guard saved.command.identity.payloadDigest == payloadDigest else { throw DomainValidationError.conflict }
            return .init(read: current, disposition: .saved)
        }
        if let prior = cancelled[operationID] {
            guard prior.0 == payloadDigest, prior.1 == expectedBasis else { throw DomainValidationError.conflict }
            return .init(read: current, disposition: .discarded)
        }
        let review = try await reviews.lookup(operationID: operationID, spaceID: expectedBasis.spaceID)
        guard review != nil || lostReview else { throw DomainValidationError.conflict }
        if let review {
            guard review.command.identity.payloadDigest == payloadDigest, review.basis == expectedBasis else {
                throw DomainValidationError.conflict
            }
            try await reviews.discardForUITest(review, current: current)
        }
        cancelled[operationID] = (payloadDigest, expectedBasis)
        return .init(read: current, disposition: .discarded)
    }
}
