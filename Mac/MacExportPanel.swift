import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacExportPanel: View {
    let session: NativeDataExportSession
    @Binding var saving: Bool
    @State private var selected: Set<SpaceID> = []
    @State private var keptCode = false
    @State private var loaded = false
    @State private var placing = false
    @State private var failed = false

    var body: some View {
        Group {
            if session.isBusy || saving {
                ProgressView()
            } else if let delivery = session.delivery {
                if session.canDisclose { review(delivery) }
            } else if session.retentionPending {
                Text("The original file may have been saved. Check it before retrying.")
                Button("Check original") { Task { await session.checkOriginalRetention() } }
                if session.originalRetentionAbsent {
                    Button("Retry") { Task { await session.retryOriginalRetention() } }
                }
            } else {
                scope
            }
            if session.failed || failed {
                Text(LocalizedStringKey(session.failureExplanationKey))
            }
        }
        .disabled(!session.canDisclose || placing)
        .onAppear {
            if !loaded, let space = session.selectedSpaceID { selected = [space]; loaded = true }
        }
        .onChange(of: session.delivery?.prepared.id) {
            keptCode = false; failed = false
        }
    }

    @ViewBuilder private var scope: some View {
        Section("Spaces") {
            ForEach(session.books, id: \.spaceID) { book in
                Toggle(
                    book.name,
                    isOn: Binding(
                        get: { selected.contains(book.spaceID) },
                        set: { if $0 { selected.insert(book.spaceID) } else { selected.remove(book.spaceID) } }))
            }
            if session.books.isEmpty {
                Button("Retry") { Task { await session.load() } }
            }
        }
        Section {
            Button("Create encrypted backup") { prepare(.protectedBackup) }.accessibilityIdentifier("macBackup")
            Button("Export JSON") { prepare(.json) }
            Button("Export CSV") { prepare(.recordCSV) }
        }.disabled(selected.isEmpty)
        if !session.pending.isEmpty {
            Section("Saved exports") {
                ForEach(session.pending, id: \.prepared.id) { original in
                    Button(original.prepared.suggestedFilename) {
                        Task { await session.resume(artifactID: original.prepared.id) }
                    }
                }
            }
        }
    }

    private func prepare(_ format: NativeDataDeliveryFormat) {
        let spaces = session.books.map(\.spaceID).filter { selected.contains($0) }
        guard !spaces.isEmpty else { return }
        Task { await session.prepare(format: format, spaceIDs: spaces) }
    }

    @ViewBuilder private func review(_ delivery: NativeDataDeliverySnapshot) -> some View {
        let prepared = delivery.prepared
        Section("File scope") {
            Text(verbatim: prepared.suggestedFilename).textSelection(.enabled)
            Text(prepared.archive.capturedAt, format: .dateTime.year().month().day().hour().minute())
            ForEach(prepared.archive.books, id: \.source.basis.spaceID) { snapshot in
                if let book = session.books.first(where: { $0.spaceID == snapshot.source.basis.spaceID }) {
                    Text(verbatim: book.name).font(Font.allo(.body, weight: .medium))
                }
                if prepared.payload.isRecordCSV {
                    Text("CSV contains opening balances, account movements and category allocations.")
                    Text("CSV cannot restore drafts, settings or financial history.")
                } else {
                    MacArchiveFacts(snapshot: snapshot, includesAttachments: !prepared.payload.requiresReadableReview)
                }
            }
        }
        if prepared.payload.requiresReadableReview {
            Text("Attachment files are not in this file. Use an encrypted backup to keep them.")
        }
        switch delivery.state {
        case .awaitingReview:
            approve(prepared)
            Button("Keep review for later") { Task { await session.clearReview() } }
        case .completed:
            Text("File saved and verified.").accessibilityIdentifier("fileVerified")
            Button("Done") { Task { await session.clearReview() } }
        case .delivering:
            Text("File delivery is not confirmed. Check the original file before retrying.")
            Button("Check original") { Task { await session.checkRetainedOriginal() } }
        case .ready, .cancelled, .failed, .unknown:
            if delivery.state == .unknown { Text("Delivery outcome is unknown. Retry keeps the original file.") }
            if delivery.state == .failed { Text("File delivery failed. The original prepared file is kept.") }
            Button(delivery.state == .ready ? "Save file" : "Retry original export") {
                Task { await save(prepared) }
            }.accessibilityIdentifier("saveBackupFile")
            if delivery.state == .ready || delivery.state == .cancelled {
                Button("Keep review for later") { Task { await session.clearReview() } }
            }
        }
    }

    @ViewBuilder private func approve(_ prepared: NativePreparedDataDelivery) -> some View {
        if case .protectedBackup(let backup) = prepared.payload {
            Section("Recovery code") {
                Text("Save the recovery code separately. The backup cannot be opened without it.")
                Text(verbatim: backup.recoveryCode.displayText)
                    .font(Font.allo(.body).monospacedDigit()).textSelection(.enabled).fixedSize(
                        horizontal: false, vertical: true)
                Toggle("I have kept the recovery code", isOn: $keptCode)
                Button("Continue") { Task { await session.confirmRecoveryCode(backup.recoveryCode) } }
                    .disabled(!keptCode)
            }
        } else {
            Section {
                Text("Anyone with the file can read it. Keep it in a private folder.")
                Button("Allow readable export") { Task { await session.approveJSON() } }
            }
        }
    }

    private func save(_ prepared: NativePreparedDataDelivery) async {
        guard session.canDisclose, !placing, !saving else { return }
        placing = true
        defer { placing = false }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = prepared.suggestedFilename
        guard await panel.begin() == .OK, let url = panel.url, url.isFileURL, session.canDisclose,
            session.delivery?.prepared.id == prepared.id
        else { return }
        saving = true
        defer { saving = false }
        guard let attempt = await session.begin() else { return }
        guard session.canDisclose else {
            _ = await session.finish(attempt, outcome: .cancelled)
            return
        }
        do {
            try await Self.write(attempt.bytes, to: url)
            failed = !(await session.finish(attempt, destination: url))
        } catch {
            failed = true
            _ = await session.finish(attempt, outcome: .unknown)
        }
    }

    @concurrent private static func write(_ bytes: Data, to url: URL) async throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        try Task.checkCancellation()
        try bytes.write(to: url, options: .atomic)
    }
}
