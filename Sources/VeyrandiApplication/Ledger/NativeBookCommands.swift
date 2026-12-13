public import Foundation
public import VeyrandiCore

public struct NativeBookCommands: Sendable {
    public enum Outcome: Sendable {
        case accepted(FinancialEngineRead)
        case rejected(FinancialEngineRead, any Error)
        case changedAuthority
        case unknown
    }

    private let repository: any LedgerRepository
    private let reviews: any NativeLedgerCommandReviewStore
    private let executor: any NativeReviewedCommandExecutor

    public init(
        repository: any LedgerRepository, reviews: any NativeLedgerCommandReviewStore,
        executor: any NativeReviewedCommandExecutor
    ) {
        self.repository = repository
        self.reviews = reviews
        self.executor = executor
    }

    public func source(for basis: CalculationReadBasis, in spaceID: SpaceID) async throws -> FinancialEngineRead {
        let current = try await repository.read(spaceID: spaceID)
        guard matches(current.basis, basis) else { throw DomainValidationError.conflict }
        return current
    }

    private func matches(_ current: CalculationReadBasis, _ reviewed: CalculationReadBasis) -> Bool {
        current.spaceID == reviewed.spaceID && current.storeID == reviewed.storeID
            && current.principal == reviewed.principal && current.accessRevision == reviewed.accessRevision
    }

    public func prepare(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, source: FinancialEngineRead, at instant: Date
    ) async throws -> NativeReviewedLedgerCommand {
        guard source.basis == expectedBasis else { throw DomainValidationError.conflict }
        let operation = command.identity.operationID
        let space = expectedBasis.spaceID
        if let retained = try await reviews.lookup(operationID: operation, spaceID: space) {
            guard retained.command == command, retained.basis == expectedBasis else {
                throw DomainValidationError.conflict
            }
            return retained
        }
        let review = try NativeReviewedLedgerCommand(command: command, source: source, preparedAt: instant)
        switch await retainEntry(review) {
        case .retained: return review
        case .notRetained(let error), .unknown(let error): throw error
        }
    }

    public enum EntryRetention: Sendable {
        case retained
        case notRetained(any Error)
        case unknown(any Error)
    }

    public func retainEntry(_ review: NativeReviewedLedgerCommand) async -> EntryRetention {
        let failure: (any Error)?
        do {
            try await reviews.retain(review)
            failure = nil
        } catch {
            failure = error
        }
        do {
            let stored = try await reviews.lookup(operationID: review.operationID, spaceID: review.basis.spaceID)
            if stored == review { return .retained }
            if stored == nil, let failure { return .notRetained(failure) }
            return .unknown(DomainValidationError.conflict)
        } catch {
            return .unknown(error)
        }
    }

    public func commit(_ review: NativeReviewedLedgerCommand, at instant: Date) async -> Outcome {
        do {
            let accepted = try await executor.execute(review, at: instant)
            return .accepted(accepted.read)
        } catch {
            do {
                let current = try await repository.read(spaceID: review.basis.spaceID)
                guard matches(current.basis, review.basis) else { return .changedAuthority }
                if review.hasAcceptedReceipt(in: current) { return .accepted(current) }
                return .rejected(current, error)
            } catch {
                return .unknown
            }
        }
    }
}

extension NativeBookCommands {
    public func pendingEntry(in current: FinancialEngineRead) async throws -> NativeReviewedLedgerCommand? {
        let retained = try await reviews.read(spaceID: current.basis.spaceID)
        for review in retained {
            guard review.basis.isSameStoreNotNewer(than: current.basis) else { throw DomainValidationError.conflict }
            if review.hasAcceptedReceipt(in: current) {
                try await reviews.acknowledge(review, accepted: current)
            } else {
                return review
            }
        }
        return nil
    }

    public func settleEntry(_ review: NativeReviewedLedgerCommand, at instant: Date) async throws
        -> NativeReviewedCommandAbandonment
    {
        if try await reviews.lookup(operationID: review.operationID, spaceID: review.basis.spaceID) == nil {
            return try await executor.cancelLostReview(
                operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
                expectedBasis: review.basis, at: instant)
        }
        return try await executor.abandon(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis, at: instant)
    }
}
