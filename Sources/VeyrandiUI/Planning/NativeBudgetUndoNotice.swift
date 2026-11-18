public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// The one status notice of the last budget write on Planning. It has no timer: it stays until the next budget
/// write or a dismiss (DESIGN.md section 2). Only a created, saved, or removed budget offers Undo. An Undo whose save
/// outcome is unknown keeps the notice: neither a dismiss nor a newer write replaces it before a retry settles it.
@MainActor @Observable
public final class NativeBudgetUndoNotice {
    public enum Message: Hashable, Sendable {
        case created, saved, removed, allocationChanged, reviewChanged, couldNotSave, unknownOutcome, reservedCash

        /// The English catalog key of the notice text.
        public var key: String {
            switch self {
            case .created: "Budget created"
            case .saved: "Budget saved"
            case .removed: "Budget removed"
            case .allocationChanged: "Budget allocation changed"
            case .reviewChanged: "Review changed"
            case .couldNotSave: "Could not save"
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .reservedCash: "Release the reserved cash before you remove this budget."
            }
        }
    }

    /// Every new notice text, also an equal one, changes `token`, so that VoiceOver hears each post.
    public private(set) var message: Message? {
        didSet { token &+= 1 }
    }
    public private(set) var token = 0
    /// Changes after each Undo that restored a budget, so that Planning can move the focus to a stable control.
    public private(set) var restoredCount = 0
    public private(set) var undo: NativeBudgetUndo?
    public private(set) var isUndoing = false
    /// The Undo command of the current notice. A retry sends the same command, so it cannot apply twice.
    private var submission: NativeBudgetSubmission?

    public init() {}

    /// Undo stays available only while the notice states the write that it reverses.
    public var canUndo: Bool {
        guard undo != nil, let message else { return false }
        return [.created, .saved, .removed].contains(message)
    }

    public var canRetry: Bool { undo != nil && (message == .couldNotSave || message == .unknownOutcome) }

    /// The Undo command may be stored or not; only a retry of the same command settles it.
    public var isUnresolved: Bool { submission?.failure == .unknownOutcome }

    public var canClose: Bool { !isUndoing && !isUnresolved }

    /// Replaces the notice with the receipt of a created, saved, or removed budget.
    public func post(_ receipt: NativeBudgetUndo) {
        guard !isUnresolved else { return }
        dropSubmission(); undo = receipt
        switch receipt.kind {
        case .created: message = .created
        case .saved: message = .saved
        case .removed: message = .removed
        }
    }

    /// Replaces the notice with the Undo of an editor save. Without a receipt in `read` it clears, so that the
    /// notice never names an older write.
    public func postSave(
        original: BudgetPlan?, originalTarget: FundingTarget? = nil, budgetID: EntityID<Budget>,
        read: FinancialEngineRead?
    ) {
        guard let read,
            let receipt = try? NativeBudgetUndo.afterSave(
                original: original, originalTarget: originalTarget, budgetID: budgetID, read: read)
        else {
            clear()
            return
        }
        post(receipt)
    }

    /// Replaces the notice with a message that has no Undo, for example after a Cover.
    public func post(_ value: Message) {
        guard !isUnresolved else { return }
        dropSubmission(); undo = nil; message = value
    }

    public func clear() {
        guard canClose else { return }
        dropSubmission(); undo = nil; message = nil
    }

    /// Restores the earlier budget. A newer change of the budget refuses the Undo and states "Review changed".
    /// A stale basis checks the budget again at once, so the notice states that refusal, not a failed save.
    public func runUndo(ledger: NativeLedgerSession, at instant: Date = Date()) async {
        guard !isUndoing, let undo else { return }
        isUndoing = true
        defer { isUndoing = false }
        for _ in 0..<2 {
            guard let model = undoSubmission(undo, ledger: ledger, at: instant) else { return }
            await model.submit(at: instant)
            if model.saved {
                restored()
                return
            }
            guard model.failure == .conflict else {
                message = model.failure == .unknownOutcome ? .unknownOutcome : .couldNotSave
                return
            }
            guard await model.reviewAgain() else {
                if model.saved {
                    restored()
                    return
                }
                message = model.failure == .unknownOutcome ? .unknownOutcome : .couldNotSave
                return
            }
            submission = nil
        }
        message = .couldNotSave
    }

    /// The retained Undo command, or a new one from the current read. Nil after a refusal, which sets the notice.
    private func undoSubmission(
        _ undo: NativeBudgetUndo, ledger: NativeLedgerSession, at instant: Date
    ) -> NativeBudgetSubmission? {
        if let submission, submission.ledger === ledger { return submission }
        guard let read = ledger.financialRead else {
            message = .couldNotSave
            return nil
        }
        do {
            let prepared = try NativeBudgetRemoval.prepareUndo(
                undo, read: read, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            let model = NativeBudgetSubmission(ledger: ledger)
            model.prepare(prepared)
            submission = model
            return model
        } catch let refusal as NativeBudgetRemoval.Refusal {
            refuse(refusal == .reservedCash ? .reservedCash : .reviewChanged)
        } catch DomainValidationError.scopeMismatch {
            refuse(.reviewChanged)
        } catch {
            message = .couldNotSave
        }
        return nil
    }

    /// A failed Undo is still kept as a reviewed command, which Unfinished changes can save later. A notice that
    /// goes away takes that command back, so an Undo that the person no longer sees cannot apply.
    private func dropSubmission() {
        if let model = submission, model.pending != nil, !model.saved {
            Task { await model.reviewAgain() }
        }
        submission = nil
    }

    private func restored() {
        submission = nil; undo = nil; message = nil
        restoredCount &+= 1
    }

    private func refuse(_ value: Message) {
        submission = nil; undo = nil; message = value
    }
}
