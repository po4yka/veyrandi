public import Foundation
public import Observation
import VeyrandiApplication
public import VeyrandiCore

/// One proposal or move review owns its submitted command and outcome.
@MainActor @Observable
public final class NativeCashBudgetReviewSubmission {
    public struct Pending: Equatable, Sendable {
        public let command: LedgerCommand
        public let expectedBasis: CalculationReadBasis
        public init(command: LedgerCommand, expectedBasis: CalculationReadBasis) {
            self.command = command; self.expectedBasis = expectedBasis
        }
    }
    public let ledger: NativeLedgerSession
    public private(set) var pending: Pending?
    public private(set) var isSubmitting = false
    public private(set) var saved = false
    public private(set) var failure: NativeLedgerSession.Failure?

    public init(ledger: NativeLedgerSession) { self.ledger = ledger }

    @discardableResult
    public func prepare(_ review: Pending) -> Bool {
        guard !isSubmitting, !saved, pending == nil || pending == review else { return false }
        pending = review
        return true
    }

    public func submit(at instant: Date) async {
        guard !isSubmitting, !saved, let pending else { return }
        // Another save or a reload holds the session. Nothing was sent, so the failure shows and a retry sends it.
        guard !ledger.isSaving, !ledger.isLoading else { failure = .save; return }
        isSubmitting = true
        defer { isSubmitting = false }
        saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: instant)
        failure = saved ? nil : ledger.failure
    }

    @discardableResult
    public func reviewAgain() async -> Bool {
        guard !isSubmitting, !saved, !ledger.isSaving, !ledger.isLoading else { return false }
        guard let review = pending else { failure = nil; return true }
        isSubmitting = true
        defer { isSubmitting = false }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: review.command.identity.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.expectedBasis)
        switch outcome {
        case .discarded: pending = nil; failure = nil; return true
        case .saved: saved = true; failure = nil; return false
        case .blocked:
            // A conflict for a command that the ledger does not keep means that it was never retained, for
            // example when its stage failed. Nothing can apply it, so the owner may prepare again or close.
            let operation = review.command.identity.operationID
            if ledger.failure == .conflict, !ledger.pendingReviews.contains(where: { $0.operationID == operation }) {
                pending = nil; failure = nil; return true
            }
            failure = ledger.failure ?? .unknownOutcome; return false
        }
    }
}
