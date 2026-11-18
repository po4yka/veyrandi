public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Raw input is recoverable provenance; only the common reviewed-command boundary can authorize dispatch.
@MainActor @Observable
public final class NativePlanningDraftSession {
    public enum Failure: Hashable, Sendable { case storage, changedSource, unresolved }
    public let ledger: NativeLedgerSession
    public private(set) var draft: NativePlanningDraft?
    public private(set) var retained: [NativePlanningDraft] = []
    public private(set) var review: NativeReviewedLedgerCommand?
    public private(set) var saved = false
    public private(set) var busy = false
    public private(set) var failure: Failure?
    @ObservationIgnored private var pendingInput: NativePlanningDraftContent?
    @ObservationIgnored private var inputWriter: Task<Void, Never>?
    /// The draft as the store last accepted it. `draft` can be ahead of it after a failed input write, and the
    /// store removes only the value that it holds.
    @ObservationIgnored private var stored: NativePlanningDraft?

    public init(ledger: NativeLedgerSession) { self.ledger = ledger }

    public func loadDrafts() async {
        do {
            retained = try await ledger.planningDraftStore.read(spaceID: ledger.spaceID)
            if draft == nil { failure = nil }
        } catch {
            if draft == nil { failure = .storage }
        }
    }

    @discardableResult
    public func start(content: NativePlanningDraftContent, locale: Locale) async -> Bool {
        guard !busy, draft == nil, let source = ledger.financialRead else { return false }
        busy = true
        defer { busy = false }
        do {
            let value = try NativePlanningDraft(
                content: content, source: source, inputLocaleIdentifier: locale.identifier)
            draft = value
            draft = try await ledger.planningDraftStore.save(value, expectedRevision: .initial)
            stored = draft
            failure = nil
            return true
        } catch {
            // The store holds nothing, so the session holds nothing: a later discard has no draft to remove.
            draft = nil; stored = nil; failure = .storage; return false
        }
    }

    public func resume(_ value: NativePlanningDraft) async {
        guard !busy, draft == nil else { return }
        busy = true
        defer { busy = false }
        draft = value; stored = value
        await ledger.load()
        guard ledger.failure == nil, let source = ledger.financialRead else { failure = .unresolved; return }
        do {
            try value.requireSameOrigin(source)
            guard try await ledger.planningDraftStore.read(spaceID: ledger.spaceID).contains(value) else {
                throw DomainValidationError.conflict
            }
            let receipt = source.ledger.journal.first {
                $0.command.identity.operationID == value.preparedReference?.operationID
            }
            if let pointer = value.preparedReference, let receipt {
                try value.content.requireMatchingReview(receipt.command)
                guard receipt.command.identity.payloadDigest == pointer.payloadDigest else {
                    throw DomainValidationError.conflict
                }
                saved = true; failure = nil; return
            }
            let retainedReview = ledger.pendingReviews.first { $0.operationID == value.content.operationID }
            if let retainedReview {
                try value.content.requireMatchingReview(retainedReview.command)
                guard sameOrigin(retainedReview.basis, value.sourceBasis),
                    value.preparedReference == nil
                        || value.preparedReference?.payloadDigest == retainedReview.command.identity.payloadDigest
                else { throw DomainValidationError.conflict }
                review = retainedReview
                if value.preparedReference == nil { try await retainPointer(retainedReview) }
                failure = nil
            } else {
                failure = value.preparedReference == nil ? nil : .unresolved
            }
        } catch { failure = error as? DomainValidationError == .conflict ? .changedSource : .storage }
    }

    /// Bindings publish complete raw edits synchronously; one writer then compares accepted revisions.
    public func updateInput(_ content: NativePlanningDraftContent) {
        guard !busy, !saved, review == nil, var value = draft, value.preparedReference == nil else { return }
        value.content = content
        draft = value; pendingInput = content
        if inputWriter == nil { inputWriter = Task { await writePendingInput() } }
    }

    public func pause() async -> Bool {
        guard !busy, !saved, draft != nil else { return false }
        busy = true
        defer { busy = false }
        await flushInput()
        guard failure != .unresolved, failure != .changedSource else { return false }
        do {
            if let review, draft?.preparedReference == nil { try await retainPointer(review) }
            if failure != nil, let value = draft {
                draft = try await ledger.planningDraftStore.save(value, expectedRevision: value.revision)
                stored = draft
            }
            guard failure != .unresolved, failure != .changedSource else { return false }
            failure = nil; draft = nil; stored = nil
            await loadDrafts()
            return failure == nil
        } catch { failure = .storage; return false }
    }

    /// Stage never dispatches. A failed pointer write leaves the exact common review recoverable.
    public func stage(_ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date) async -> Bool {
        guard !busy, !saved, let value = draft, value.content.operationID == command.identity.operationID,
            sameOrigin(value.sourceBasis, expectedBasis)
        else { failure = .changedSource; return false }
        if value.preparedReference != nil, review == nil { failure = .unresolved; return false }
        do { try value.content.requireMatchingReview(command) } catch { failure = .changedSource; return false }
        busy = true
        defer { busy = false }
        await flushInput()
        guard failure == nil || review != nil else { return false }
        if let review, review.command != command || review.basis != expectedBasis {
            failure = .changedSource; return false
        }
        guard
            let retainedReview = await ledger.retainReviewedCommand(command, expectedBasis: expectedBasis, at: instant)
        else { failure = ledger.failure == .conflict ? .changedSource : .storage; return false }
        review = retainedReview
        do { try await retainPointer(retainedReview); failure = nil; return true } catch {
            failure = .storage; return false
        }
    }

    /// True when no draft remains. A session whose draft was never stored has nothing to discard, so the form
    /// that owns it can close.
    public func discard() async -> Bool {  // swiftlint:disable:this cyclomatic_complexity
        guard !busy else { return false }
        guard let value = draft else { return true }
        busy = true
        defer { busy = false }
        await flushInput()
        if let review, !saved {
            let outcome = await ledger.abandonReviewedCommand(
                operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
                expectedBasis: review.basis)
            switch outcome {
            case .blocked: failure = .unresolved; return false
            case .saved: saved = true; failure = nil; return false
            case .discarded: break
            }
        } else if let pointer = value.preparedReference, !saved {
            // The review of this pointer is lost. The executor checks the receipt under the store lock: only a
            // command with no financial outcome is cancelled, and the draft can then go.
            let outcome = await ledger.abandonReviewedCommand(
                operationID: pointer.operationID, payloadDigest: pointer.payloadDigest,
                expectedBasis: value.sourceBasis, lostReview: true)
            switch outcome {
            case .blocked: failure = .unresolved; return false
            case .saved: saved = true; failure = nil; return false
            case .discarded: break
            }
        }
        do {
            guard let actual = stored ?? draft else { return false }
            try await ledger.planningDraftStore.discard(actual, expectedRevision: actual.revision)
            draft = nil; stored = nil; failure = nil
            await loadDrafts()
            return failure == nil
        } catch { failure = .storage; return false }
    }

    public func finishAccepted() async {
        guard let value = draft, let pointer = value.preparedReference, let read = ledger.financialRead,
            sameOrigin(value.sourceBasis, read.basis),
            read.ledger.journal.contains(where: {
                $0.command.identity.operationID == pointer.operationID
                    && $0.command.identity.payloadDigest == pointer.payloadDigest
            })
        else { failure = .unresolved; return }
        saved = true
        do {
            let actual = stored ?? value
            try await ledger.planningDraftStore.discard(actual, expectedRevision: actual.revision)
            draft = nil; stored = nil; failure = nil
            retained.removeAll { $0.id == value.id }
        } catch { failure = .storage }
    }

}

extension NativePlanningDraftSession {
    private func sameOrigin(_ lhs: CalculationReadBasis, _ rhs: CalculationReadBasis) -> Bool {
        lhs.spaceID == rhs.spaceID && lhs.storeID == rhs.storeID && lhs.principal == rhs.principal
            && lhs.accessRevision == rhs.accessRevision
    }
    private func retainPointer(_ review: NativeReviewedLedgerCommand) async throws {
        guard var value = draft, value.content.operationID == review.operationID,
            sameOrigin(value.sourceBasis, review.basis)
        else { throw DomainValidationError.conflict }
        try value.content.requireMatchingReview(review.command)
        value.preparedReference = try .init(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest)
        draft = try await ledger.planningDraftStore.save(value, expectedRevision: value.revision)
        stored = draft
    }
    private func flushInput() async {
        while let writer = inputWriter { await writer.value }
    }
    private func writePendingInput() async {
        while let content = pendingInput {
            pendingInput = nil
            guard var value = draft else { break }
            value.content = content
            do {
                var accepted = try await ledger.planningDraftStore.save(value, expectedRevision: value.revision)
                stored = accepted
                if let pendingInput { accepted.content = pendingInput }
                draft = accepted; failure = nil
            } catch { failure = .storage; pendingInput = nil; break }
        }
        inputWriter = nil
    }
}
