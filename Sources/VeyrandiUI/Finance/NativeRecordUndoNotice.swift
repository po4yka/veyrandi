public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// The one notice of the last Trash or in-place edit of a record, or of the last Approve of a planned payment. It has
/// no timer: it stays until the next such write or a dismiss (DESIGN.md section 2). A retry sends the same command,
/// so it cannot apply twice, and an unknown outcome keeps the notice until that retry settles it.
@MainActor @Observable
public final class NativeRecordUndoNotice {
    public enum Message: Hashable, Sendable {
        case movedToTrash, recordUpdated, restored, reviewChanged, couldNotSave, unknownOutcome
        case paymentApproved, paymentChanged

        /// The English catalog key of the notice text.
        public var key: String {
            switch self {
            case .movedToTrash: "Moved to Trash"
            case .recordUpdated: "Record updated"
            case .restored: "Restored"
            case .reviewChanged: "Review changed"
            case .couldNotSave: "Could not save"
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .paymentApproved: "Payment approved"
            case .paymentChanged: "The payment changed. Nothing was undone."
            }
        }
    }

    private enum Reversal {
        case trash(Set<EntityID<LedgerEvent>>)
        case edit(prior: LedgerEvent, edited: LedgerEvent)
        case approval(NativeOccurrenceApproval)
    }

    private struct Submission {
        let command: LedgerCommand
        let basis: CalculationReadBasis
        let instant: Date
        let ledger: NativeLedgerSession
    }

    /// Every new notice text, also an equal one, changes `token`, so that VoiceOver hears each post.
    public private(set) var message: Message? { didSet { token &+= 1 } }
    public private(set) var token = 0
    public private(set) var isUndoing = false
    private var reversal: Reversal?
    private var submission: Submission?
    @ObservationIgnored private var announced: Int?

    public init() {}

    public var canUndo: Bool {
        guard reversal != nil, let message else { return false }
        return [.movedToTrash, .recordUpdated, .paymentApproved].contains(message)
    }
    public var canRetry: Bool { submission != nil && (message == .couldNotSave || message == .unknownOutcome) }
    public var canClose: Bool { !isUndoing && message != .unknownOutcome }

    public func postTrash(_ records: Set<EntityID<LedgerEvent>>, ledger: NativeLedgerSession) {
        guard message != .unknownOutcome, let book = ledger.book,
            NativeRecordUndo.trashGroup(of: records, in: book) != nil
        else { return }
        dropSubmission(); reversal = .trash(records); message = .movedToTrash
    }

    public func postEdit(prior: LedgerEvent, ledger: NativeLedgerSession) {
        guard message != .unknownOutcome, let edited = ledger.book?.events.first(where: { $0.id == prior.id }) else {
            return
        }
        dropSubmission(); reversal = .edit(prior: prior, edited: edited); message = .recordUpdated
    }

    /// The notice of a saved Approve. Undo trashes its record and returns the payment to pending.
    public func postApproval(_ approval: NativeOccurrenceApproval) {
        guard message != .unknownOutcome else { return }
        dropSubmission(); reversal = .approval(approval); message = .paymentApproved
    }

    /// True one time for each notice text. The stack under a sheet shows the same banner, and only one speaks.
    public func claimAnnouncement() -> Bool {
        guard announced != token else { return false }
        announced = token
        return true
    }

    public func clear() {
        guard canClose else { return }
        dropSubmission(); reversal = nil; message = nil
    }

    /// A failed Undo is still kept as a reviewed command, which Unfinished changes can save later. A notice that
    /// goes away takes that command back, so an Undo that the person no longer sees cannot apply.
    private func dropSubmission() {
        if let current = submission, message == .couldNotSave {
            Task { await current.ledger.releaseUnsaved(current.command, expectedBasis: current.basis) }
        }
        submission = nil
    }

    public func runUndo(ledger: NativeLedgerSession, at instant: Date = Date()) async {
        guard !isUndoing, canUndo || canRetry else { return }
        isUndoing = true
        defer { isUndoing = false }
        // An approval has its own texts: the payment is pending again in place, and a refusal names the payment.
        let approval = if case .approval = reversal { true } else { false }
        guard let current = submission ?? prepare(ledger: ledger, at: instant) else {
            reversal = nil; message = approval ? .paymentChanged : .reviewChanged
            return
        }
        submission = current
        let accepted = await ledger.commit(current.command, expectedBasis: current.basis, at: current.instant)
        if accepted {
            submission = nil; reversal = nil; message = approval ? nil : .restored
        } else if ledger.failure == .unknownOutcome {
            message = .unknownOutcome
        } else if ledger.failure == .conflict {
            // This undo is dropped, so its command leaves no kept review.
            await ledger.releaseUnsaved(current.command, expectedBasis: current.basis)
            submission = nil; reversal = nil; message = approval ? .paymentChanged : .reviewChanged
        } else {
            message = .couldNotSave
        }
    }

    /// Nil when a newer change of the records leaves nothing that this notice can reverse.
    private func prepare(ledger: NativeLedgerSession, at instant: Date) -> Submission? {
        guard let read = ledger.financialRead, let reversal else { return nil }
        let book = read.ledger
        let command: LedgerCommand?
        switch reversal {
        case .trash(let records):
            command = NativeRecordUndo.trashGroup(of: records, in: book).flatMap {
                try? NativeRecordActions.restore(
                    $0, book: book, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            }
        case .edit(let prior, let edited):
            command = try? NativeRecordActions.revert(
                (edited: edited, prior: prior), book: book, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
        case .approval(let approval):
            command =
                (try? NativeOccurrenceCommands.undoApproval(
                    approval, read: read,
                    stamp: .init(operationID: UUID(), deviceID: ledger.deviceID, instant: instant)))?.command
        }
        return command.map { .init(command: $0, basis: read.basis, instant: instant, ledger: ledger) }
    }
}
