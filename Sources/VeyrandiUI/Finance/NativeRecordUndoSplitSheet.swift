#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordUndoSplitSheet: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var commit = NativeRecordCommit()

        var body: some View {
            NavigationStack {
                LumenList {
                    NativeRecordCommitFailure(commit: commit) {
                        Task { await finish(commit.retry(ledger: ledger)) }
                    }
                    Section {
                        NativeTransactionRow(event: event)
                        Text.shell("The original returns as it was.")
                    }
                    if commit.rejected {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                    Button(role: .destructive) {
                        undo()
                    } label: {
                        Text.shell("Undo split")
                    }
                    .disabled(commit.saving)
                    .accessibilityIdentifier("native.record.split.undoConfirm")
                }
                .navigationTitle(Text.shell("Undo split"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(commit.saving || commit.failure == .unknownOutcome)
                    }
                }
            }
            .interactiveDismissDisabled(commit.saving || commit.failure == .unknownOutcome)
            .onDisappear { Task { await commit.release(ledger: ledger) } }
        }

        private func undo() {
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, id in
                        guard let current = read.ledger.events.first(where: { $0.id == event.id }) else {
                            throw DomainValidationError.conflict
                        }
                        return try NativeRecordSplit.undo(
                            current, book: read.ledger, deviceID: ledger.deviceID, operationID: id, at: instant)
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }
#endif
