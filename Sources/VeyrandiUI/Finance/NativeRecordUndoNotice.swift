public import Foundation
public import Observation
import VeyrandiApplication
public import VeyrandiCore

/// The one notice of the last Trash or in-place edit of a record. It has no timer: it stays until the next such
/// write or a dismiss (DESIGN.md section 2). A retry sends the same command, so it cannot apply twice, and an
/// unknown outcome keeps the notice until that retry settles it.
@MainActor @Observable
public final class NativeRecordUndoNotice {
    public enum Message: Hashable, Sendable {
        case movedToTrash, recordUpdated, restored, reviewChanged, couldNotSave, unknownOutcome

        /// The English catalog key of the notice text.
        public var key: String {
            switch self {
            case .movedToTrash: "Moved to Trash"
            case .recordUpdated: "Record updated"
            case .restored: "Restored"
            case .reviewChanged: "Review changed"
            case .couldNotSave: "Could not save"
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            }
        }
    }

    private enum Reversal {
        case trash(Set<EntityID<LedgerEvent>>)
        case edit(prior: LedgerEvent, edited: LedgerEvent)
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

    public init() {}

    public var canUndo: Bool { reversal != nil && (message == .movedToTrash || message == .recordUpdated) }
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
        guard let current = submission ?? prepare(ledger: ledger, at: instant) else {
            reversal = nil; message = .reviewChanged
            return
        }
        submission = current
        let accepted = await ledger.commit(current.command, expectedBasis: current.basis, at: current.instant)
        if accepted {
            submission = nil; reversal = nil; message = .restored
        } else if ledger.failure == .unknownOutcome {
            message = .unknownOutcome
        } else if ledger.failure == .conflict {
            // This undo is dropped, so its command leaves no kept review.
            await ledger.releaseUnsaved(current.command, expectedBasis: current.basis)
            submission = nil; reversal = nil; message = .reviewChanged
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
        }
        return command.map { .init(command: $0, basis: read.basis, instant: instant, ledger: ledger) }
    }
}
