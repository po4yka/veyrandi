public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public actor SwiftDataReviewedCommandExecutor: NativeReviewedCommandExecutor, NativeCancelledLedgerCommandReading {
    private let ledger: SwiftDataLedgerRepository
    private let reviews: SwiftDataLedgerCommandReviewStore
    private let cancellationObserver: (@Sendable (LedgerCommitStage) throws -> Void)?
    public init(
        ledger: SwiftDataLedgerRepository, reviews: SwiftDataLedgerCommandReviewStore,
        cancellationObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) {
        self.ledger = ledger; self.reviews = reviews; self.cancellationObserver = cancellationObserver
    }
    public func execute(
        _ review: NativeReviewedLedgerCommand, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try LedgerStoreGate.withOrderedStores([ledger.storeURL, reviews.storeURL, reviews.cancellationURL]) {
            let current = try ledger.readLocked(spaceID: review.basis.spaceID)
            try requireIdentity(current.basis, expected: review.basis)
            guard try cancellationDisk.lookup(review.operationID, spaceID: review.basis.spaceID) == nil else {
                throw DomainValidationError.conflict
            }
            let retained = try reviews.lookupLocked(operationID: review.operationID, spaceID: review.basis.spaceID)
            guard review.hasAcceptedReceipt(in: current) || retained == review else {
                throw DomainValidationError.conflict
            }
            let accepted = try ledger.applyLocked(review.command, expectedBasis: review.basis, at: instant)
            try reviews.removeLocked(review)
            return accepted
        }
    }
    public func abandon(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment {
        try LedgerStoreGate.withOrderedStores([ledger.storeURL, reviews.storeURL, reviews.cancellationURL]) {
            let current = try ledger.readLocked(spaceID: expectedBasis.spaceID)
            // A sync rebuild raises the access generation. Such a review can never run, so it must stay discardable.
            // A review of another store or another person can never run here either: `execute` refuses its identity.
            let foreign =
                expectedBasis.spaceID == current.basis.spaceID
                && (expectedBasis.storeID != current.basis.storeID || expectedBasis.principal != current.basis.principal)
            guard foreign || expectedBasis.isSameStoreNotNewer(than: current.basis) else {
                throw DomainValidationError.conflict
            }
            let retained = try reviews.lookupLocked(operationID: operationID, spaceID: expectedBasis.spaceID)
            if let prior = try cancellationDisk.lookup(operationID, spaceID: expectedBasis.spaceID) {
                guard prior.payloadDigest == payloadDigest, prior.basis == expectedBasis else {
                    throw DomainValidationError.conflict
                }
                if let retained {
                    try requireReview(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
                }
                if let retained { try reviews.removeLocked(retained) }
                return .init(read: current, disposition: .discarded)
            }
            if let receipt = current.ledger.journal.first(where: { $0.command.identity.operationID == operationID }) {
                guard receipt.command.identity.payloadDigest == payloadDigest else {
                    throw DomainValidationError.conflict
                }
                if let retained {
                    try requireReview(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
                }
                if let retained { try reviews.removeLocked(retained) }
                return .init(read: current, disposition: .saved)
            }
            guard let retained else { throw DomainValidationError.conflict }
            try requireReview(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
            if foreign {
                // The cancellation rows belong to this store and person, so this removal writes none. Without the
                // review, and with another identity, the command still cannot run.
                try reviews.removeLocked(retained)
                return .init(read: current, disposition: .discarded)
            }
            let cancellation = try NativeCancelledLedgerCommand(
                operationID: operationID, payloadDigest: payloadDigest, basis: expectedBasis, cancelledAt: instant)
            // Cancellation is durable before the review is removed. A failed removal cannot revive execution.
            try cancellationDisk.retain(cancellation, observer: cancellationObserver)
            try reviews.removeLocked(retained)
            return .init(read: current, disposition: .discarded)
        }
    }
    public func cancelledCommands(spaceID: SpaceID) async throws -> [NativeCancelledLedgerCommand] {
        try LedgerStoreGate.withOrderedStores([ledger.storeURL, reviews.cancellationURL]) {
            let current = try ledger.readLocked(spaceID: spaceID)
            let rows = try cancellationDisk.read(spaceID: spaceID)
            guard rows.allSatisfy({ $0.basis.isSameStoreNotNewer(than: current.basis) }) else {
                throw DomainValidationError.scopeMismatch
            }
            return rows
        }
    }
    private var cancellationDisk: NativeCancelledCommandDisk { .init(url: reviews.cancellationURL) }
    private func requireIdentity(_ current: CalculationReadBasis, expected: CalculationReadBasis) throws {
        guard current.spaceID == expected.spaceID, current.storeID == expected.storeID,
            current.principal == expected.principal, current.accessRevision == expected.accessRevision,
            current.storeGeneration >= expected.storeGeneration
        else { throw DomainValidationError.conflict }
    }
    private func requireReview(
        _ review: NativeReviewedLedgerCommand, operationID: UUID, digest: String, basis: CalculationReadBasis
    ) throws {
        guard review.operationID == operationID, review.command.identity.payloadDigest == digest, review.basis == basis
        else {
            throw DomainValidationError.conflict
        }
    }
}
