#if os(iOS)
    import Foundation
    public import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct NativeDataRestoreKey: EnvironmentKey {
        static let defaultValue: NativeDataRestoreSession? = nil
    }
    extension EnvironmentValues {
        var nativeDataRestoreSession: NativeDataRestoreSession? {
            get { self[NativeDataRestoreKey.self] }
            set { self[NativeDataRestoreKey.self] = newValue }
        }
    }
    public extension View {
        func nativeDataRestore(_ session: NativeDataRestoreSession?) -> some View {
            environment(\.nativeDataRestoreSession, session)
        }
    }
    struct NativeDataRestoreLink: View {
        @Environment(\.nativeDataRestoreSession) private var session
        var body: some View {
            if let session {
                NavigationLink {
                    NativeDataRestore(session: session)
                } label: {
                    Text.shell("Restore local backup")
                }
                .accessibilityIdentifier("native.data.restore.open")
            }
        }
    }
    public struct NativeDataRestoreButton: View {
        let session: NativeDataRestoreSession
        let onClose: () -> Void
        @State private var presented = false
        public init(session: NativeDataRestoreSession, onClose: @escaping () -> Void) {
            self.session = session; self.onClose = onClose
        }
        public var body: some View {
            Button {
                presented = true
            } label: {
                Text.shell("Restore local backup")
            }
            .accessibilityIdentifier("native.data.restore.recover")
            .sheet(isPresented: $presented, onDismiss: finish, content: { page })
        }
        private var page: some View {
            NavigationStack {
                NativeDataRestore(session: session)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { presented = false }
                                .accessibilityIdentifier("native.data.restore.close")
                        }
                    }
            }
        }
        private func finish() {
            if session.accepted != nil { onClose() }
        }
    }
    struct NativeDataRestore: View {
        let session: NativeDataRestoreSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeAutomaticBackupSession) private var automatic
        @Environment(\.nativeFileSyncSession) private var fileSync
        @State private var selection = NativeRestoreSelection()
        @State private var name = ""
        @State private var importing = false
        @State private var importRequest: UUID?
        @State private var askDiscard = false
        @FocusState private var editingCode: Bool
        private var failureMessage: Text {
            if session.accepted != nil {
                Text.shell(
                    "The backup was restored. Opening its local space could not be confirmed. Try opening it again.")
            } else if session.codeFailed, !selection.failed {
                Text.shell(
                    "This recovery code does not open this backup. Enter it again or choose another file.")
            } else {
                Text.shell("Restore could not be confirmed. Your original records and pending review are kept.")
            }
        }
        var body: some View {
            LumenList {
                if session.canDisclose {
                    if let accepted = session.accepted {
                        NativeDataRestoreResult(session: session, accepted: accepted)
                    } else if let review = session.review {
                        NativeDataRestoreReview(session: session, review: review, askDiscard: $askDiscard)
                    } else {
                        input
                        if !session.pending.isEmpty { pending }
                        if !session.results.isEmpty { NativeDataRestoreHistory(results: session.results) }
                    }
                }
                if let preparation = session.preparation {
                    LumenWaitStatus(label: "Preparing restore") { preparation.cancel() }
                } else if session.isBusy || selection.request != nil {
                    LumenSpinner().lumenHold().lumenOpenRows()
                }
                if session.failed || selection.failed {
                    failureMessage.fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("native.data.restore.failure")
                }
            }
            .navigationTitle(Text.shell("Restore local backup")).toolbarTitleDisplayMode(.inline)
            .task {
                if name.isEmpty { session.replacing = nil }
                await session.load()
            }
            .task {
                await fileSync?.load(); await automatic?.load()
            }
            .fileImporter(
                isPresented: $importing, allowedContentTypes: [.data], allowsMultipleSelection: false,
                onCompletion: { [importRequest] result in
                    guard let importRequest else { return }
                    guard session.canDisclose, !session.isBusy, !session.hasOriginalPreparation else {
                        selection.cancel(importRequest)
                        return
                    }
                    switch result {
                    case .success(let urls):
                        selection.complete(importRequest, file: urls.first.map { NativeRestoreFile(url: $0) })
                    case .failure: selection.complete(importRequest, file: nil)
                    }
                },
                onCancellation: { [importRequest] in
                    if let importRequest { selection.cancel(importRequest) }
                }
            )
            .toolbar {
                if editingCode {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            editingCode = false
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier("native.data.restore.inputDone")
                    }
                }
            }
            .onChange(of: session.canDisclose) { _, permitted in
                if !permitted { selection.conceal(); importing = false; editingCode = false }
            }
            .onDisappear {
                selection.conceal(); importing = false; editingCode = false
            }
            .confirmationDialog(Text.shell("Discard restore review?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task {
                        if await session.discard() {
                            selection = .init(); name = ""; editingCode = false
                        }
                    }
                } label: {
                    Text.shell("Discard review")
                }
                .accessibilityIdentifier("native.data.restore.discard.confirm")
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep review")
                }
            } message: {
                Text.shell("Only this pending restore is removed. Saved records and separate backup files are kept.")
            }
        }
        private var nameBinding: Binding<String> {
            .init(get: { hidden ? "" : name }, set: { if !hidden { name = $0 } })
        }

        private var input: some View {
            Section {
                Text.shell("Choose an encrypted local backup and enter the recovery code you kept separately.")
                    .fixedSize(horizontal: false, vertical: true)
                if selection.pendingID == nil { backupFields }
                if session.hasOriginalPreparation {
                    Button {
                        askDiscard = true
                    } label: {
                        Text.shell("Discard review")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.restore.discardOriginal")
                }
                SecureField(text: $selection.code) { Text.shell("Recovery code").foregroundStyle(Lumen.secondaryInk) }
                    .disabled(selection.request != nil)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .keyboardType(.asciiCapable).focused($editingCode)
                    .accessibilityIdentifier("native.data.restore.code")
                Button {
                    editingCode = false
                    session.preparation = Task {
                        defer { session.preparation = nil }
                        guard selection.canReview else { return }
                        if let pendingID = selection.pendingID {
                            await session.resume(operationID: pendingID, recoveryText: selection.code)
                        } else if let file = selection.file {
                            defer { withExtendedLifetime(file) {} }
                            await session.prepare(atURL: file.url, recoveryText: selection.code, name: name)
                        }
                        if session.review != nil { selection.code = "" }
                    }
                } label: {
                    Text.shell("Review restore")
                }
                .buttonStyle(.actionCapsule)
                .disabled(!selection.canReview || (selection.pendingID == nil && name.isEmpty))
                .accessibilityIdentifier("native.data.restore.review")
            }
            .disabled(session.isBusy || !session.canDisclose)
        }
        private var backupFields: some View {
            Group {
                Button {
                    importRequest = selection.begin()
                    importing = true
                } label: {
                    Text.shell("Choose backup file")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.hasOriginalPreparation)
                .accessibilityIdentifier("native.data.restore.file")
                if let file = selection.file {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Backup file") : file.url.lastPathComponent
                    ).font(Font.allo(.footnote))
                }
                TextField(text: nameBinding) { Text.shell("New local space name").foregroundStyle(Lumen.secondaryInk) }
                    .disabled(session.hasOriginalPreparation || hidden || session.replacing != nil)
                    .accessibilityIdentifier("native.data.restore.name")
                NativeRestoreChoices(session: session, selection: $selection, name: $name)
            }
        }

        private var pending: some View {
            Section {
                ForEach(session.pending, id: \.identity.operationID) { intent in
                    Button {
                        selection = .init(pendingID: intent.identity.operationID)
                    } label: {
                        VStack(alignment: .leading) {
                            Text.shell("Resume original restore")
                            Text(verbatim: intent.identity.operationID.uuidString).font(Font.allo(.footnote))
                        }
                    }
                    .disabled(!session.canResume(operationID: intent.identity.operationID))
                    .accessibilityIdentifier("native.data.restore.resume.\(intent.identity.operationID.uuidString)")
                }
            } header: {
                Text.shell("Pending restores")
            }
        }
    }
#endif
