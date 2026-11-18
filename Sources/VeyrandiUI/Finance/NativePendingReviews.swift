#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePendingReviews: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var selection: NativeReviewedLedgerCommand?

        var body: some View {
            List {
                if ledger.reviewStorageUnavailable {
                    Text.shell("Saved reviews could not be opened. Your records are kept.")
                }
                if ledger.pendingReviews.isEmpty && ledger.foreignReviews.isEmpty && !ledger.reviewStorageUnavailable {
                    Text.shell("No unfinished changes")
                }
                // A review of another store or person is listed too, so that it can be discarded.
                ForEach(ledger.pendingReviews + ledger.foreignReviews, id: \.operationID) { review in
                    Button {
                        selection = review
                    } label: {
                        VStack(alignment: .leading) {
                            Text.shell("Review unfinished changes")
                            Text(review.preparedAt, format: .dateTime.year().month().day().hour().minute())
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }.accessibilityIdentifier("native.review.\(review.operationID.uuidString)")
                }
                Button {
                    Task { await ledger.load() }
                } label: {
                    Text.shell("Check outcomes")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.isLoading || ledger.isSaving)
            }
            .navigationTitle(Text.shell("Unfinished changes"))
            .accessibilityIdentifier("native.reviews")
            .sheet(isPresented: .init(get: { selection != nil }, set: { if !$0 { selection = nil } })) {
                if let review = selection {
                    NativePendingReviewDetail(review: review)
                }
            }
        }
    }

    private struct NativePendingReviewDetail: View {
        let review: NativeReviewedLedgerCommand
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var saved = false
        @State private var busy = false

        private var current: Bool { ledger.financialRead?.basis == review.basis }
        private var accepted: Bool { ledger.financialRead.map(review.hasAcceptedReceipt) ?? false }

        @ViewBuilder private var outcome: some View {
            if saved || accepted {
                Text.shell("Changes saved").accessibilityIdentifier("native.review.saved")
            } else {
                NativeReviewedCommandContent(review: review)
                if current {
                    Text.shell("These reviewed changes have not been confirmed as saved.")
                    Button {
                        busy = true
                        Task {
                            saved = await ledger.commit(
                                review.command, expectedBasis: review.basis, at: Date())
                            busy = false
                        }
                    } label: {
                        Text.shell("Save reviewed changes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(busy || ledger.isSaving || ledger.isLoading)
                    .accessibilityIdentifier("native.review.confirm")
                } else {
                    Text.shell("The source changed. Open the item and review it again before saving.")
                    // These reviewed changes can never run on the changed source, so the person can remove them.
                    Button(role: .destructive) {
                        busy = true
                        Task {
                            let result = await ledger.abandonReviewedCommand(
                                operationID: review.operationID,
                                payloadDigest: review.command.identity.payloadDigest, expectedBasis: review.basis)
                            busy = false
                            switch result {
                            case .saved: saved = true
                            case .discarded: dismiss()
                            case .blocked: break
                            }
                        }
                    } label: {
                        Text.shell("Discard changes")
                    }
                    .disabled(busy || ledger.isSaving || ledger.isLoading)
                    .accessibilityIdentifier("native.review.discard")
                }
                if ledger.failure != nil {
                    Text.shell("The outcome is not confirmed. Check the original receipt before retrying.")
                }
            }
        }

        var body: some View {
            NavigationStack {
                List {
                    outcome
                    Button {
                        Task { await ledger.load() }
                    } label: {
                        Text.shell("Check outcomes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(busy || ledger.isLoading || ledger.isSaving)
                }
                .navigationTitle(Text.shell("Review unfinished changes"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }.disabled(busy)
                    }
                }
            }
            .interactiveDismissDisabled(busy)
        }
    }
#endif
