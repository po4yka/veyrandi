public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeBudgetUndoNotice {
    public enum Message: Hashable, Sendable {
        case created, saved, removed, allocationChanged, reviewChanged, couldNotSave, unknownOutcome, reservedCash

        public var key: String {
            switch self {
            case .created: "Budget created"
            case .saved: "Budget saved"
            case .removed: "Budget removed"
            case .allocationChanged: "Budget allocation changed"
            case .reviewChanged: "Review changed"
            case .couldNotSave: "Could not save"
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .reservedCash: "Free up the money set aside before you remove this budget."
            }
        }
    }

    public private(set) var message: Message? {
        didSet { token &+= 1 }
    }
    public private(set) var token = 0
    public private(set) var restoredCount = 0
    public private(set) var undo: NativeBudgetUndo?
    public private(set) var isUndoing = false
    private var submission: NativePlanningSubmission<NativeBudgetPrepared>?

    public init() {}

    public var canUndo: Bool {
        guard undo != nil, let message else { return false }
        return [.created, .saved, .removed].contains(message)
    }

    public var canRetry: Bool { undo != nil && (message == .couldNotSave || message == .unknownOutcome) }

    public var isUnresolved: Bool { submission?.failure == .unknownOutcome }

    public var canClose: Bool { !isUndoing && !isUnresolved }

    public func post(_ receipt: NativeBudgetUndo) {
        guard !isUnresolved else { return }
        dropSubmission(); undo = receipt
        switch receipt.kind {
        case .created: message = .created
        case .saved: message = .saved
        case .removed: message = .removed
        }
    }

    public func postSave(
        original: BudgetPlan?, originalTarget: FundingTarget? = nil, budgetID: EntityID<Budget>,
        read: FinancialEngineRead?
    ) {
        guard let read else {
            clear()
            return
        }
        do {
            post(
                try NativeBudgetUndo.afterSave(
                    original: original, originalTarget: originalTarget, budgetID: budgetID, read: read))
        } catch {
            clear()
        }
    }

    public func post(_ value: Message) {
        guard !isUnresolved else { return }
        dropSubmission(); undo = nil; message = value
    }

    public func clear() {
        guard canClose else { return }
        dropSubmission(); undo = nil; message = nil
    }

    public func runUndo(ledger: NativeLedgerSession, at instant: Date? = nil) async {
        let instant = ledger.instant(instant)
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

    private func undoSubmission(
        _ undo: NativeBudgetUndo, ledger: NativeLedgerSession, at instant: Date
    ) -> NativePlanningSubmission<NativeBudgetPrepared>? {
        if let submission, submission.ledger === ledger { return submission }
        guard let read = ledger.financialRead else {
            message = .couldNotSave
            return nil
        }
        do {
            let prepared = try NativeBudgetRemoval.prepareUndo(
                undo, read: read, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            let model = NativePlanningSubmission<NativeBudgetPrepared>(ledger: ledger)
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
