import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeBankImportSession {
    public var undone: Bool { undoSubmission?.saved == true }

    public func undo() async {
        guard undoSubmission == nil, submission?.saved == true, let importedCommand,
            let read = ledger.financialRead
        else { return }
        undoPrepareFailed = false
        let instant = ledger.instant(nil)
        do {
            let command = try NativeImportCommand.undo(
                importedCommand, book: read.ledger, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            let model = NativeCorrectionSubmission(ledger: ledger, origin: .importFile)
            undoSubmission = model
            guard await model.prepare(command, source: read, at: instant) else { return }
            await model.submit(at: ledger.instant(nil))
            if model.saved { evaluate() }
        } catch {
            undoPrepareFailed = true
        }
    }

    public func retryUndo() async {
        guard let undoSubmission else { return }
        if !undoSubmission.isRetained, await !undoSubmission.retryRetention() { return }
        await undoSubmission.submit(at: ledger.instant(nil))
        if undoSubmission.saved { evaluate() }
    }
}
