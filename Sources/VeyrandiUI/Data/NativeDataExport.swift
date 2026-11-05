#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativeDataExportKey: EnvironmentKey {
        static let defaultValue: NativeDataExportSession? = nil
    }
    extension EnvironmentValues {
        var nativeDataExportSession: NativeDataExportSession? {
            get { self[NativeDataExportKey.self] }
            set { self[NativeDataExportKey.self] = newValue }
        }
    }
    public extension View {
        func nativeDataExport(_ session: NativeDataExportSession?) -> some View {
            environment(\.nativeDataExportSession, session)
        }
    }

    struct NativeDataExport: View {
        let session: NativeDataExportSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var selectedSpaces: Set<SpaceID> = []
        @State private var exportAttempt: NativeDataDeliveryAttempt?
        @State private var showsRecovery = false
        @State private var keptCode = false

        var body: some View {
            List {
                NativeDataRestoreLink()
                if let delivery = session.delivery {
                    if delivery.state == .awaitingReview {
                        if showsRecovery {
                            NativeDataRecoveryReview(session: session, delivery: delivery, keptCode: $keptCode)
                        } else {
                            scope(delivery)
                            reviewAction(delivery)
                        }
                    } else {
                        scope(delivery)
                        result(delivery)
                    }
                } else if session.retentionPending {
                    retentionRecovery
                } else {
                    creation
                    pendingOriginals
                }
                if session.isBusy { ProgressView().accessibilityLabel(Text.shell("Preparing file")) }
                if session.failed {
                    Text.shell(LocalizedStringKey(session.failureExplanationKey))
                }
            }
            .navigationTitle(Text.shell("Local data"))
            .task {
                await session.load()
                if selectedSpaces.isEmpty, let selected = session.selectedSpaceID { selectedSpaces = [selected] }
            }
            .onDisappear { session.cancelPreparation() }
            .background {
                if let attempt = exportAttempt, let delivery = session.delivery {
                    NativeDataFileExporter(
                        attempt: attempt, delivery: delivery,
                        onOutcome: { outcome in
                            Task {
                                _ = await session.finish(attempt, outcome: outcome)
                                if exportAttempt?.id == attempt.id { exportAttempt = nil }
                            }
                        },
                        onSaved: { destination in
                            Task {
                                _ = await session.finish(attempt, destination: destination)
                                if exportAttempt?.id == attempt.id { exportAttempt = nil }
                            }
                        }
                    )
                    .id(attempt.id)
                }
            }
            .onChange(of: session.canDisclose) { _, permitted in
                if !permitted, let attempt = exportAttempt {
                    exportAttempt = nil
                    Task { _ = await session.finish(attempt, outcome: .unknown) }
                }
            }
        }

    }

    private extension NativeDataExport {
        private var creation: some View {
            Section {
                let labels = try? NativeLocalBookLabels(fullRegistryBooks: session.books)
                ForEach(session.books, id: \.spaceID) { book in
                    Toggle(
                        isOn: Binding(
                            get: { selectedSpaces.contains(book.spaceID) },
                            set: { selected in
                                if selected {
                                    selectedSpaces.insert(book.spaceID)
                                } else {
                                    selectedSpaces.remove(book.spaceID)
                                }
                            })
                    ) {
                        Text(
                            verbatim: (try? labels?.label(for: book, hidden: hidden, locale: locale))
                                ?? Localizer(locale: locale)("Unavailable"))
                    }
                    .disabled(session.isBusy)
                    .accessibilityIdentifier("native.data.export.book.\(book.spaceID.rawValue.uuidString)")
                }
                creationActions
            }
            .disabled(session.isBusy || !session.canDisclose)
        }

        @ViewBuilder private var creationActions: some View {
            Button {
                prepare(.protectedBackup)
            } label: {
                Text.shell("Create encrypted backup")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.data.backup.new")
            .disabled(selectedSpaces.isEmpty)
            Button {
                prepare(.json)
            } label: {
                Text.shell("Export readable JSON")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.data.json.new")
            .disabled(selectedSpaces.isEmpty)
            Button {
                prepare(.recordCSV)
            } label: {
                Text.shell("Export record CSV")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.data.csv.new")
            .disabled(selectedSpaces.isEmpty)
        }

        private var pendingOriginals: some View {
            Section {
                ForEach(session.pending, id: \.prepared.id) { original in
                    Button {
                        Task { await session.resume(artifactID: original.prepared.id) }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(verbatim: original.prepared.suggestedFilename)
                                .fixedSize(horizontal: false, vertical: true)
                            NativeDataDeliveryStatus(state: original.state)
                        }
                    }
                    .accessibilityIdentifier("native.data.export.resume.\(original.prepared.id.uuidString)")
                }
            } header: {
                Text.shell("Unfinished local files")
                    .accessibilityIdentifier("native.data.export.pending")
            }
            .disabled(session.isBusy || !session.canDisclose)
        }
        private var retentionRecovery: some View {
            Section {
                Text.shell(
                    "Local storage did not confirm the original file. Check it before retrying."
                )
                Button {
                    Task { await session.checkOriginalRetention() }
                } label: {
                    Text.shell("Check original file")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.data.export.checkRetention")
                Button {
                    Task { await session.retryOriginalRetention() }
                } label: {
                    Text.shell("Retry retaining original file")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.data.export.retryRetention")
            }
            .disabled(session.isBusy || !session.canDisclose)
        }

        private func prepare(_ format: NativeDataDeliveryFormat) {
            guard !selectedSpaces.isEmpty else { return }
            showsRecovery = false; keptCode = false
            Task {
                await session.prepare(
                    format: format,
                    spaceIDs: session.books.filter { selectedSpaces.contains($0.spaceID) }.map(\.spaceID))
            }
        }
        private func scope(_ delivery: NativeDataDeliverySnapshot) -> some View {
            Section {
                Text.shell(delivery.prepared.payload.requiresReadableReview ? "File scope" : "Backup scope")
                    .accessibilityIdentifier("native.data.backup.scope")
                Text(verbatim: delivery.prepared.suggestedFilename)
                    .font(.footnote).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.data.export.filename")
                ForEach(delivery.prepared.archive.books, id: \.source.basis.spaceID) { book in
                    if hidden {
                        Text(
                            verbatim: (try? NativeLocalBookLabels.originalScopeLabel(
                                spaceID: book.source.basis.spaceID,
                                orderedSpaceIDs: delivery.prepared.archive.books.map { $0.source.basis.spaceID },
                                locale: locale))
                                ?? Localizer(locale: locale)("Unavailable")
                        )
                        .accessibilityIdentifier(
                            "native.data.export.scope.\(book.source.basis.spaceID.rawValue.uuidString)")
                    } else if let descriptor = session.books.first(where: { $0.spaceID == book.source.basis.spaceID }) {
                        Text(verbatim: descriptor.name)
                            .accessibilityIdentifier(
                                "native.data.export.scope.\(book.source.basis.spaceID.rawValue.uuidString)")
                    }
                    ForEach(book.source.ledger.accounts, id: \.id) { account in
                        Text(verbatim: hidden ? Localizer(locale: locale)("Account") : account.name)
                    }
                }
                capturedFamilies(delivery)
            }
        }
        @ViewBuilder private func capturedFamilies(_ delivery: NativeDataDeliverySnapshot) -> some View {
            if case .recordCSV = delivery.prepared.payload {
                Text.shell(
                    "CSV contains current opening and account-movement rows."
                )
                Text.shell("CSV cannot restore drafts, settings or financial history.")
                Text.shell("Attachment files are not in this file. Use an encrypted backup to keep them.")
            } else {
                Text.shell("Accepted records and financial history")
                Text.shell("Entry and Planning drafts")
                Text.shell("Pending changes and cancelled actions")
                Text.shell("Analysis history and personal settings")
                capturedAttachments(delivery)
                LabeledContent {
                    Text(delivery.prepared.archive.protectedRestores.count, format: .number)
                } label: {
                    Text.shell("Pending restores")
                }
                NavigationLink {
                    NativeDataDeliveryEvidence(
                        records: delivery.prepared.archive.deliveryHistory
                            + delivery.prepared.archive.books.flatMap {
                                $0.importedSources.flatMap(\.deliveryHistory)
                            })
                } label: {
                    Text.shell("Prepared file history")
                }
                .accessibilityIdentifier("native.data.export.evidence")
                Text.shell("Prepared file history retains original facts, file sizes and checksums.")
                Text.shell("Recovery codes and delivery keys are excluded.")
                Text.shell("Credentials and cloud or provider delivery are excluded.")
            }

        }

        @ViewBuilder private func capturedAttachments(_ delivery: NativeDataDeliverySnapshot) -> some View {
            if case .protectedBackup = delivery.prepared.payload {
                let attachments = delivery.prepared.archive.books.flatMap(\.attachments)
                LabeledContent {
                    Text(attachments.count, format: .number)
                } label: {
                    Text.shell("Attachments")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.data.export.attachments")
                if !attachments.isEmpty {
                    LabeledContent {
                        Text(
                            attachments.reduce(Int64(0)) { $0 + Int64($1.attachment.attachment.descriptor.byteCount) },
                            format: .byteCount(style: .file))
                    } label: {
                        Text.shell("Attachment size")
                    }
                }
            } else {
                Text.shell("Attachment files are not in this file. Use an encrypted backup to keep them.")
            }
        }

        private func reviewAction(_ delivery: NativeDataDeliverySnapshot) -> some View {
            Section {
                if delivery.prepared.payload.requiresReadableReview {
                    Text.shell(
                        delivery.prepared.payload.isRecordCSV
                            ? "CSV is readable. Record rows and their text will be disclosed."
                            : "JSON is readable. Records, notes, drafts and settings will be disclosed.")
                    Button {
                        Task { await session.approveJSON() }
                    } label: {
                        Text.shell("Allow readable export")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.json.confirm")
                } else {
                    Button {
                        showsRecovery = true
                    } label: {
                        Text.shell("Review recovery code")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.backup.confirm")
                }
                Button {
                    Task { await session.clearReview() }
                } label: {
                    Text.shell("Keep review for later")
                }
                .buttonStyle(.actionCapsule)
            }
            .disabled(session.isBusy || !session.canDisclose)
        }
    }

    private extension NativeDataExport {
        private func result(_ delivery: NativeDataDeliverySnapshot) -> some View {
            Section {
                NativeDataDeliveryStatus(state: delivery.state)
                if session.failed {
                    Button {
                        Task { await session.checkRetainedOriginal() }
                    } label: {
                        Text.shell("Check original file")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.export.checkOriginal")
                }
                if session.platformSaveReported && session.byteVerification != .matches {
                    Text.shell("The platform reported a save. The original file bytes could not be verified.")
                }
                if delivery.state == .completed {
                    Button {
                        Task { await session.clearReview() }
                    } label: {
                        Text.shell("Done")
                    }
                    .buttonStyle(.actionCapsule)
                } else if delivery.state != .delivering {
                    Button {
                        Task {
                            if let attempt = await session.begin(), session.canDisclose { exportAttempt = attempt }
                        }
                    } label: {
                        Text.shell(delivery.state == .ready ? "Save file" : "Retry original export")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy || !session.canDisclose)
                    .accessibilityIdentifier("native.data.export.save")
                }
            }
        }
    }
#endif
