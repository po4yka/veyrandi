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
        try LedgerStoreGate.withOrderedStores(ledger.writeStores + [reviews.storeURL, reviews.cancellationURL]) {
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
        try settle(operationID, payloadDigest, expectedBasis, lostReview: false, at: instant)
    }
    public func cancelLostReview(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> NativeReviewedCommandAbandonment {
        try settle(operationID, payloadDigest, expectedBasis, lostReview: true, at: instant)
    }
    private func settle(
        _ operationID: UUID, _ payloadDigest: String, _ expectedBasis: CalculationReadBasis, lostReview: Bool,
        at instant: Date
    ) throws -> NativeReviewedCommandAbandonment {
        try LedgerStoreGate.withOrderedStores(ledger.writeStores + [reviews.storeURL, reviews.cancellationURL]) {
            try settleLocked(operationID, payloadDigest, expectedBasis, lostReview: lostReview, at: instant)
        }
    }

    private func settleLocked(
        _ operationID: UUID, _ payloadDigest: String, _ expectedBasis: CalculationReadBasis, lostReview: Bool,
        at instant: Date
    ) throws -> NativeReviewedCommandAbandonment {
        let current = try ledger.readLocked(spaceID: expectedBasis.spaceID)
        let foreign = Self.isForeign(expectedBasis, current.basis)
        guard foreign || expectedBasis.isSameStoreNotNewer(than: current.basis) else {
            throw DomainValidationError.conflict
        }
        let retained = try reviews.lookupLocked(operationID: operationID, spaceID: expectedBasis.spaceID)
        if foreign {
            guard let retained else { throw DomainValidationError.conflict }
            try requireAndRemove(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
            return .init(read: current, disposition: .discarded)
        }
        if let receipt = current.ledger.receipt(for: operationID) {
            guard receipt.command.identity.payloadDigest == payloadDigest else {
                throw DomainValidationError.conflict
            }
            try requireAndRemove(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
            return .init(read: current, disposition: .saved)
        }
        if let prior = try cancellationDisk.lookup(operationID, spaceID: expectedBasis.spaceID) {
            guard prior.payloadDigest == payloadDigest,
                lostReview
                    ? prior.basis.isSameStoreNotNewer(than: current.basis)
                    : prior.basis == expectedBasis
            else { throw DomainValidationError.conflict }
            try requireAndRemove(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
            return .init(read: current, disposition: .discarded)
        }
        guard retained != nil || lostReview else { throw DomainValidationError.conflict }
        if let retained {
            try requireReview(retained, operationID: operationID, digest: payloadDigest, basis: expectedBasis)
        }
        let cancellation = try NativeCancelledLedgerCommand(
            operationID: operationID, payloadDigest: payloadDigest, basis: expectedBasis, cancelledAt: instant)
        try cancellationDisk.retain(cancellation, observer: cancellationObserver)
        try removeRetained(retained)
        return .init(read: current, disposition: .discarded)
    }

    private static func isForeign(_ expected: CalculationReadBasis, _ current: CalculationReadBasis) -> Bool {
        expected.spaceID == current.spaceID
            && (expected.storeID != current.storeID || expected.principal != current.principal)
    }

    private func requireAndRemove(
        _ retained: NativeReviewedLedgerCommand?, operationID: UUID, digest: String, basis: CalculationReadBasis
    ) throws {
        if let retained {
            try requireReview(retained, operationID: operationID, digest: digest, basis: basis)
        }
        try removeRetained(retained)
    }

    private func removeRetained(_ retained: NativeReviewedLedgerCommand?) throws {
        if let retained { try reviews.removeLocked(retained) }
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
