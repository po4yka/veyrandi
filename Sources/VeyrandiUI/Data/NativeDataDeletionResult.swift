#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    /// The host keeps this outside the retired book's Settings and financial mount until acknowledgement.
    public struct NativeDataDeletionResult: View {
        private let session: NativeDataDeletionSession
        public init(session: NativeDataDeletionSession) { self.session = session }
        public var body: some View {
            NavigationStack {
                List {
                    if session.canDisclose, let accepted = session.accepted {
                        savedResult(accepted)
                    } else if session.canDisclose, session.unknown {
                        unknownResult
                    }
                }
                .navigationTitle(Text.shell("Local data"))
            }
        }
        private func savedResult(_ accepted: NativeLocalBookDeletionAcceptance) -> some View {
            Section {
                Text.shell("Local space removed").accessibilityIdentifier("native.data.delete.saved")
                if accepted.cleanup == .deferred {
                    Text.shell("File or delivery-key cleanup is pending. The original deletion is saved.")
                    Button {
                        Task { _ = await session.retryCleanup(operationID: accepted.receipt.operationID) }
                    } label: {
                        Text.shell("Retry local cleanup")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy)
                    .accessibilityIdentifier("native.data.delete.retryCleanup")
                } else {
                    Text.shell("Owned local files and delivery keys were removed.")
                        .accessibilityIdentifier("native.data.delete.cleanupComplete")
                }
                Text.shell("Other spaces, personal settings and separately saved backups are kept.")
                NativeDataDeletionCopies(session: session)
                if session.failed {
                    Text.shell("Local data could not be checked. The original operation is kept.")
                }
                Button {
                    Task { await session.acknowledgeResult() }
                } label: {
                    Text.shell("Continue")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.data.delete.continue")
            }
        }
        private var unknownResult: some View {
            Section {
                Text.shell("The original deletion outcome is unknown.")
                    .accessibilityIdentifier("native.data.delete.unknownResult")
                Text.shell("Financial records stay closed until the original result is checked.")
                Button {
                    Task { await session.checkOriginalResult() }
                } label: {
                    Text.shell("Check original result")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.data.delete.checkOriginal")
                Button {
                    Task { _ = await session.retryOriginalDeletion() }
                } label: {
                    Text.shell("Retry original deletion")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.data.delete.retryOriginal")
                if session.failed {
                    Text.shell("Local data could not be checked. The original operation is kept.")
                }
            }
        }
    }
#endif
