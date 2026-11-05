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
        private var confirmationTitle: LocalizedStringKey {
            session.deletesCloudCopy ? "Delete this space here and in iCloud?" : "Delete this local space?"
        }
        private var content: some View {
            List {
                if session.canDisclose {
                    if let review = session.review { reviewedScope(review) } else { chooseScope }
                    cleanup
                    if session.failed {
                        Text.shell("Local data could not be checked. The original operation is kept.")
                    }
                }
            }
        }
        var body: some View {
            NavigationStack {
                content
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
                        Text.shell(confirmationTitle),
                        isPresented: $confirm, titleVisibility: .visible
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
                    } message: {
                        if session.deletesCloudCopy {
                            Text.shell("Other devices keep their own copy until you delete it on each one.")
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
        @ViewBuilder private func reviewedScope(_ review: NativeReviewedLocalBookDeletion) -> some View {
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
                if !session.canReachCloudCopy { Text.shell("This removes data only from this device.") }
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
            if session.canReachCloudCopy { cloudScope }
        }
        private var cloudScope: some View {
            @Bindable var session = session
            return Section {
                Toggle(isOn: $session.deletesCloudCopy) { Text.shell("Also delete the iCloud copy") }
                    .disabled(session.isBusy || session.unknown)
                    .accessibilityIdentifier("native.data.delete.icloud")
            } footer: {
                if session.deletesCloudCopy {
                    VStack(alignment: .leading, spacing: 6) {
                        Text.shell("iCloud removes its copy for all your devices.")
                            .accessibilityIdentifier("native.data.delete.icloud.limit")
                        Text.shell("Other devices keep their own copy until you delete it on each one.")
                        Text.shell("They stop syncing this space.")
                    }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text.shell("Any iCloud copy stays, and other devices keep syncing it.")
                            .accessibilityIdentifier("native.data.delete.icloud.kept")
                        Text.shell("To read it here again, you need the recovery kit.")
                    }
                }
            }
        }
        private var cleanup: some View {
            Section {
                NativeDataDeletionCopies(session: session)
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

    /// The result of each copy that a deleted space had outside its local store, with its original check or retry.
    struct NativeDataDeletionCopies: View {
        let session: NativeDataDeletionSession
        private var deletions: [NativeSyncCopyDeletion] {
            var all = session.pendingCopies
            if let latest = session.copyResult, !all.contains(where: { $0.operationID == latest.operationID }) {
                all.append(latest)
            }
            return all
        }
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            ForEach(deletions, id: \.operationID) { deletion in
                Group {
                    if hidden || deletion.spaceName.isEmpty {
                        Text.shell("Local space")
                    } else {
                        Text(verbatim: deletion.spaceName)
                    }
                }
                .font(.headline)
                iCloud(deletion)
                if !deletion.localSyncRemoved {
                    Text.shell("The sync key of this space is not removed yet.")
                        .accessibilityIdentifier("native.data.delete.syncKeyPending")
                    Button {
                        Task { await session.retryCloudCopy(operationID: deletion.operationID) }
                    } label: {
                        Text.shell("Retry local cleanup")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy)
                }
                if deletion.iCloud == .kept {
                    Text.shell("Any iCloud copy stays, and other devices keep syncing it.")
                } else {
                    Text.shell("Other devices keep their own copy until you delete it on each one.")
                        .accessibilityIdentifier("native.data.delete.otherDevices")
                }
            }
        }
        @ViewBuilder private func iCloud(_ deletion: NativeSyncCopyDeletion) -> some View {
            switch deletion.iCloud {
            case .kept: EmptyView()
            case .confirmed:
                Text.shell("No copy of this space remains in iCloud.")
                    .accessibilityIdentifier("native.data.delete.icloud.confirmed")
            case .unknown:
                Text.shell("The iCloud deletion outcome is unknown.")
                    .accessibilityIdentifier("native.data.delete.icloud.unknown")
                Button {
                    Task { await session.checkCloudCopy(operationID: deletion.operationID) }
                } label: {
                    Text.shell("Check iCloud")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.data.delete.icloud.check")
            case .waiting: refused("The iCloud copy is not deleted yet.", deletion)
            case .denied: refused("iCloud did not allow the deletion. Check your iCloud account in Settings.", deletion)
            case .otherAccount: refused("This copy is in another iCloud account. Sign in to that account.", deletion)
            case .failed: refused("iCloud did not delete its copy.", deletion)
            }
        }
        @ViewBuilder private func refused(
            _ text: LocalizedStringKey, _ deletion: NativeSyncCopyDeletion
        ) -> some View {
            Text.shell(text).accessibilityIdentifier("native.data.delete.icloud.pending")
            Button {
                Task { await session.retryCloudCopy(operationID: deletion.operationID) }
            } label: {
                Text.shell("Retry iCloud deletion")
            }
            .buttonStyle(.actionCapsule)
            .disabled(session.isBusy)
            .accessibilityIdentifier("native.data.delete.icloud.retry")
        }
    }

    /// Unsettled copies stay reachable after the deleted space, also when no space remains. The list loads them:
    /// a `.task` here would never run while the rows are still empty.
    struct NativeDataDeletionPendingCopies: View {
        @Environment(\.nativeDeletionSession) private var session
        var body: some View {
            if let session, session.canDisclose {
                NativeDataDeletionCopies(session: session)
                if session.failed, !session.pendingCopies.isEmpty {
                    Text.shell("Local data could not be checked. The original operation is kept.")
                }
            }
        }
    }
#endif
