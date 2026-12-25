#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCatalogOrderReview: View {
        let ids: [EntityID<VeyrandiCore.Category>]
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeCorrectionSubmission?
        @State private var invalid = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    if submission?.saved == true {
                        Text.shell("Saved")
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .buttonStyle(.actionCapsule)
                    } else if let review = submission?.pending {
                        NativeReviewedCommandContent(review: review)
                        NativeCatalogReviewActions(submission: submission, now: ledger.now, onEdit: { dismiss() })
                    } else if invalid {
                        Text.shell("Category order changed. Close and review the current list.")
                    } else {
                        LumenWaitRows()
                    }
                }
                .lumenSheetTitle("Category order")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            Task { if await submission?.reviewAgain() == true { dismiss() } }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(submission?.canClose == false)
                    }
                }
            }
            .interactiveDismissDisabled(submission?.saved != true)
            .onDisappear { Task { await submission?.close() } }
            .task { await prepare() }
        }

        private func prepare() async {
            guard submission == nil else { return }
            let model = NativeCorrectionSubmission(ledger: ledger)
            submission = model
            guard let read = ledger.financialRead else { invalid = true; return }
            do {
                let instant = ledger.now()
                let command = try NativeCatalogPreparation.prepare(
                    .categoryOrder(ids), read: read, deviceID: ledger.deviceID, at: instant, operationID: UUID())
                if await !model.prepare(command, source: read, at: instant), model.pending == nil { invalid = true }
            } catch { invalid = true }
        }
    }
#endif
