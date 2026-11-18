public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Account and record-context editors own one immutable review until its outcome is resolved.
@MainActor @Observable
public final class NativeCorrectionSubmission {
    public let ledger: NativeLedgerSession
    public private(set) var pending: NativeReviewedLedgerCommand?
    public private(set) var isSubmitting = false
    public private(set) var isRetained = false
    public private(set) var saved = false
    public private(set) var failure: NativeLedgerSession.Failure?
    public var canClose: Bool { !isSubmitting && failure != .unknownOutcome }

    private let origin: NativeLedgerSession.ChangeOrigin
    public init(ledger: NativeLedgerSession, origin: NativeLedgerSession.ChangeOrigin = .save) {
        self.ledger = ledger
        self.origin = origin
    }
    @discardableResult
    public func prepare(_ command: LedgerCommand, source: FinancialEngineRead, at instant: Date) async -> Bool {
        guard !isSubmitting, !saved, pending == nil else { return false }
        do { pending = try .init(command: command, source: source, preparedAt: instant) } catch {
            failure = .conflict; return false
        }
        return await retryRetention()
    }
    @discardableResult
    public func retryRetention() async -> Bool {
        guard !isSubmitting, !saved, let review = pending else { return false }
        isSubmitting = true
        defer { isSubmitting = false }
        let retained = await ledger.retainReviewedCommand(
            review.command, expectedBasis: review.basis, at: review.preparedAt)
        isRetained = retained == review
        failure = isRetained ? nil : ledger.failure
        return isRetained
    }
    public func submit(at instant: Date) async {
        // The ledger waits for a load in progress. A save that it refuses is shown, not dropped.
        guard !isSubmitting, !saved, isRetained, let pending else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        saved = await ledger.commit(pending.command, expectedBasis: pending.basis, at: instant, origin: origin)
        failure = saved ? nil : ledger.failure ?? .save
    }
    /// The form closes. A review that was not saved does not stay in Unfinished changes; an unknown outcome keeps
    /// it, because only the exact command can settle it.
    public func close() async {
        guard !saved, !isSubmitting, let review = pending, failure != .unknownOutcome else { return }
        if await ledger.releaseUnsaved(review.command, expectedBasis: review.basis) == .saved { saved = true }
    }

    @discardableResult
    public func reviewAgain() async -> Bool {
        guard !isSubmitting, !saved, !ledger.isSaving, !ledger.isLoading else { return false }
        guard let review = pending else { failure = nil; return true }
        isSubmitting = true
        defer { isSubmitting = false }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis)
        switch outcome {
        case .discarded: pending = nil; isRetained = false; failure = nil; return true
        case .saved: saved = true; failure = nil; return false
        case .blocked: failure = ledger.failure ?? .unknownOutcome; return false
        }
    }
}
