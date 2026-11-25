public import Foundation
public import Observation
public import VeyrandiApplication
import VeyrandiCore

@MainActor @Observable
public final class NativeOccurrenceSubmission {
    public let ledger: NativeLedgerSession
    public private(set) var pending: NativeOccurrencePrepared?
    public private(set) var isSubmitting = false
    public private(set) var failure: NativeLedgerSession.Failure?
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
