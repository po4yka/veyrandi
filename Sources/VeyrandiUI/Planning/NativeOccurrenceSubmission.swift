public import Foundation
public import Observation
public import VeyrandiApplication
import VeyrandiCore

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

    public enum Clearing: Sendable, Equatable { case cleared, saved, blocked }

    /// Takes back a command that failed, so the sheet can show current values or prepare a new command.
    /// A saved outcome stays saved. An unknown outcome blocks, because the command can still apply. The session can
    /// also block while it loads or saves. A save that still runs blocks too: its result is not known yet, so the
    /// sheet stays open for it.
    public func clear() async -> Clearing {
        guard let pending else { return .cleared }
        guard !isSubmitting else { return .blocked }
        isSubmitting = true
        defer { isSubmitting = false }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: pending.command.identity.operationID, payloadDigest: pending.command.identity.payloadDigest,
            expectedBasis: pending.expectedBasis)
        switch outcome {
        case .saved:
            undo = pending.undo
            finish()
            return .saved
        case .discarded:
            finish()
            return .cleared
        case .blocked:
            // A conflict means the store has no way to apply this command: it was never kept, or its basis moved.
            if ledger.failure == .conflict {
                finish()
                return .cleared
            }
            failure = ledger.failure ?? failure ?? .save
            return .blocked
        }
    }

    @discardableResult
    public func abandon() async -> Bool { await clear() != .blocked }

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
