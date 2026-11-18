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
                Form {
                    if submission?.saved == true {
                        Text.shell("Saved")
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    } else if let review = submission?.pending {
                        NativeReviewedCommandContent(review: review)
                        NativeCatalogReviewActions(submission: submission, onEdit: { dismiss() })
                    } else if invalid {
                        Text.shell("Category order changed. Close and review the current list.")
                    } else {
                        ProgressView()
                    }
                }
                .navigationTitle(Text.shell("Category order"))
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
            // A review that was not saved does not stay in Unfinished changes after the form closes.
            .onDisappear { Task { await submission?.close() } }
            .task { await prepare() }
        }

        private func prepare() async {
            guard submission == nil else { return }
            let model = NativeCorrectionSubmission(ledger: ledger)
            submission = model
            guard let read = ledger.financialRead else { invalid = true; return }
            do {
                let instant = Date()
                let command = try NativeCatalogPreparation.prepare(
                    .categoryOrder(ids), read: read, deviceID: ledger.deviceID, at: instant, operationID: UUID())
                // A refused review has no pending command; without this the sheet would wait with no end.
                if await !model.prepare(command, source: read, at: instant), model.pending == nil { invalid = true }
            } catch { invalid = true }
        }
    }
#endif
