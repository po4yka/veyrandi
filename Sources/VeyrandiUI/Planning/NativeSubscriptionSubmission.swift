public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// One subscription review owns its submitted command and outcome independently of another financial action.
@MainActor @Observable
public final class NativeSubscriptionSubmission {
    public let ledger: NativeLedgerSession
    public private(set) var pending: NativeSubscriptionPrepared?
    public private(set) var isSubmitting = false
    public private(set) var saved = false
    public private(set) var accepted: SubscriptionPlan?
    public private(set) var failure: NativeLedgerSession.Failure?
    public var canClose: Bool { !isSubmitting && failure != .unknownOutcome }

    public init(ledger: NativeLedgerSession) { self.ledger = ledger }

    @discardableResult
    public func prepare(_ review: NativeSubscriptionPrepared) -> Bool {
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
        if saved, ledger.book?.journal.contains(where: { $0.command == pending.command }) == true {
            accepted = ledger.book?.planning.subscriptions.first { $0.subscription.id == pending.plan.subscription.id }
        }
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
        case .saved:
            saved = true; failure = nil
            accepted = ledger.book?.planning.subscriptions.first { $0.subscription.id == review.plan.subscription.id }
            return false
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
