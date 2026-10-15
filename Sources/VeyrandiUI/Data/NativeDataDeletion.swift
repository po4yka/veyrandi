#if os(iOS)
    import Foundation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativeDeletionSessionKey: EnvironmentKey {
        static let defaultValue: NativeDataDeletionSession? = nil
    }
    extension EnvironmentValues {
        var nativeDeletionSession: NativeDataDeletionSession? {
            get { self[NativeDeletionSessionKey.self] }
            set { self[NativeDeletionSessionKey.self] = newValue }
        }
    }
    public extension View {
        func nativeDataDeletion(_ session: NativeDataDeletionSession?) -> some View {
            environment(\.nativeDeletionSession, session)
        }
    }

    struct NativeDataDeletionLink: View {
        @Environment(\.nativeDeletionSession) private var session
        @State private var isPresented = false
        var body: some View {
            if let session {
                Button(role: .destructive) {
                    isPresented = true
                } label: {
                    Text.shell("Delete local space")
                }
                .accessibilityIdentifier("native.data.delete.open")
                .disabled(!session.canDisclose)
                .sheet(isPresented: $isPresented) { NativeDataDeletionFlow(session: session) }
                .onChange(of: session.hasUnacknowledgedResult) { _, hasResult in
                    if hasResult { isPresented = false }
                }
                .onChange(of: session.canDisclose) { _, allowed in
                    if !allowed { isPresented = false }
                }
            }
        }
    }

    private struct NativeDataDeletionFlow: View {
        let session: NativeDataDeletionSession
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var replacement: SpaceID?
        @State private var confirm = false
        private var remaining: [NativeLocalBook] {
            session.value?.books.filter { $0.spaceID != session.value?.selectedSpaceID } ?? []
        }
        var body: some View {
            NavigationStack {
                List {
                    if session.canDisclose {
                        if let review = session.review { reviewedScope(review) } else { chooseScope }
                        cleanup
                        if session.failed {
                            Text.shell("Local data could not be checked. The original operation is kept.")
                        }
                    }
                }
                .navigationTitle(Text.shell("Delete local space"))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            session.cancelReview(); dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(session.isBusy || session.unknown)
                    }
                }
                .interactiveDismissDisabled(session.isBusy || session.unknown)
                .task { await session.load() }
                .confirmationDialog(
                    Text.shell("Delete this local space?"), isPresented: $confirm, titleVisibility: .visible
                ) {
                    Button(role: .destructive) {
                        Task { _ = await session.accept() }
                    } label: {
                        Text.shell("Delete local space")
                    }
                    .accessibilityIdentifier("native.data.delete.confirm")
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Cancel")
                    }
                }
            }
        }
        private var chooseScope: some View {
            Section {
                if let book = session.value?.books.first(where: { $0.spaceID == session.value?.selectedSpaceID }) {
                    spaceName(book)
                    if !remaining.isEmpty {
                        Picker(selection: $replacement) {
                            Text.shell("Choose a remaining space").tag(Optional<SpaceID>.none)
                            ForEach(Array(remaining.enumerated()), id: \.element.spaceID) { index, book in
                                Group {
                                    if hidden {
                                        HStack {
                                            Text.shell("Local space"); Text(verbatim: String(index + 1))
                                        }
                                    } else {
                                        Text(verbatim: book.name)
                                    }
                                }
                                .tag(Optional(book.spaceID))
                            }
                        } label: {
                            Text.shell("Continue in")
                        }
                        .accessibilityIdentifier("native.data.delete.replacement")
                    }
                    Button {
                        Task { await session.prepare(replacementSpaceID: replacement) }
                    } label: {
                        Text.shell("Review local deletion")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy || (!remaining.isEmpty && replacement == nil))
                    .accessibilityIdentifier("native.data.delete.review")
                } else {
                    Text.shell("No local space is selected.")
                }
            }
        }
        private func spaceName(_ book: NativeLocalBook) -> some View {
            Group {
                if hidden { Text.shell("Local space") } else { Text(verbatim: book.name) }
            }
            .font(.headline)
        }
        private func reviewedScope(_ review: NativeReviewedLocalBookDeletion) -> some View {
            Section {
                Text.shell("Review local deletion").accessibilityIdentifier("native.data.delete.scope")
                if let book = review.registry.books.first(where: { $0.spaceID == review.source.spaceID }) {
                    spaceName(book)
                }
                Text.shell("All records, budgets, goals, debts and financial history in this space are removed.")
                Text.shell("Entry and planning drafts are removed.")
                Text.shell("Analysis history, pending changes and imported source history are removed.")
                Text.shell("Protected restore inputs for this space and its original restore receipts are retired.")
                Text.shell("Other spaces, personal settings and separately saved backups are kept.")
                Text.shell("This removes data only from this device.")
                if session.unknown {
                    Text.shell("The deletion outcome is unknown. Check the original result.")
                    Button {
                        Task { await session.checkOriginalResult() }
                    } label: {
                        Text.shell("Check original result")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.delete.check")
                }
                Button(role: .destructive) {
                    confirm = true
                } label: {
                    Text.shell(session.failed ? "Retry original deletion" : "Delete local space")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.data.delete.requestConfirmation")
            }
        }
        private var cleanup: some View {
            Section {
                ForEach(session.pendingCleanup, id: \.operationID) { receipt in
                    Text.shell("Local space removed; file cleanup is pending.")
                    Button {
                        Task { _ = await session.retryCleanup(operationID: receipt.operationID) }
                    } label: {
                        Text.shell("Retry file cleanup")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy)
                    .accessibilityIdentifier("native.data.delete.retryCleanup.\(receipt.operationID.uuidString)")
                }
            }
        }
    }
#endif
