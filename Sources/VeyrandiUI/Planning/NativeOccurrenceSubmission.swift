public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// One sheet owns its prepared command. A retry uses the same command, so it applies the change once.
@MainActor @Observable
public final class NativeOccurrenceSubmission {
    public let ledger: NativeLedgerSession
    public private(set) var pending: NativeOccurrencePrepared?
    public private(set) var isSubmitting = false
    public private(set) var failure: NativeLedgerSession.Failure?
    /// The way back from the last saved change, until the next one.
    public private(set) var undo: NativeOccurrenceUndo?
    public var canClose: Bool { !isSubmitting && failure != .unknownOutcome }

    public init(ledger: NativeLedgerSession) { self.ledger = ledger }

    @discardableResult
    public func submit(_ prepared: NativeOccurrencePrepared, at instant: Date) async -> Bool {
        guard !isSubmitting, pending == nil || pending == prepared else { return false }
        pending = prepared
        return await send(prepared, at: instant)
    }

    @discardableResult
    public func retry(at instant: Date) async -> Bool {
        guard let pending, !isSubmitting else { return false }
        return await send(pending, at: instant)
    }

    /// Takes back a command that failed. A saved outcome stays saved. Otherwise the sheet shows current values.
    @discardableResult
    public func abandon() async -> Bool {
        guard let pending, !isSubmitting else { return true }
        isSubmitting = true
        defer { isSubmitting = false }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: pending.command.identity.operationID, payloadDigest: pending.command.identity.payloadDigest,
            expectedBasis: pending.expectedBasis)
        switch outcome {
        case .saved: undo = pending.undo; finish()
        case .discarded: finish()
        case .blocked: failure = ledger.failure ?? .unknownOutcome; return false
        }
        return true
    }

    private func send(_ prepared: NativeOccurrencePrepared, at instant: Date) async -> Bool {
        isSubmitting = true
        defer { isSubmitting = false }
        let saved = await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
        if saved {
            undo = prepared.undo
            finish()
        } else {
            failure = ledger.failure ?? .save
        }
        return saved
    }

    private func finish() {
        pending = nil
        failure = nil
    }
}
