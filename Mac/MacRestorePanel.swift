import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacRestorePanel: View {
    let ledger: MacLedger
    let session: NativeDataRestoreSession
    @Binding var busy: Bool
    @State private var file: URL?
    @State private var name = ""
    @State private var code = ""
    @State private var confirmed = false
    @State private var discarding = false
    @State private var pending: UUID?
    @State private var choosing = false

    private var available: Bool {
        !ledger.changingBook && !ledger.retentionUnknown && ledger.pendingEntry == nil
            && !session.isBusy && !busy && !choosing && session.canDisclose
    }

    var body: some View {
        if session.isBusy || busy {
            ProgressView()
        } else if session.canDisclose {
            Group {
                if let accepted = session.accepted {
                    Section("Private copies") {
                        ForEach(accepted.receipt.destinations, id: \.book.spaceID) { Text(verbatim: $0.book.name) }
                        Button("Open restored space") { open() }
                    }
                } else if let review = session.review {
                    details(review)
                } else {
                    inputs
                }
                if session.failed {
                    Text("Check the file, recovery code and access to this book.")
                }
                if session.accepted == nil && (session.review != nil || session.hasOriginalPreparation) {
                    Button("Discard review", role: .destructive) { discarding = true }
                        .confirmationDialog("Discard the restore review?", isPresented: $discarding) {
                            Button("Discard review", role: .destructive) {
                                Task {
                                    if await session.discard() { clear() }
                                }
                            }
                        }
                }
            }.disabled(!available)
        }
    }

    @ViewBuilder private var inputs: some View {
        Section("Encrypted backup") {
            Text("Restore creates private copies. Your current spaces stay in place.")
            Button("Choose backup…") { Task { await choose() } }.disabled(session.hasOriginalPreparation)
                .accessibilityIdentifier("chooseBackup")
            if let file {
                Text(verbatim: file.lastPathComponent)
                TextField("New space name", text: $name).disabled(session.hasOriginalPreparation)
            }
            if file != nil || pending != nil {
                SecureField("Recovery code", text: $code)
                Button("Review private copies") { prepare() }
                    .disabled(
                        code.isEmpty || (pending == nil && name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    )
            }
        }
        if !session.pending.isEmpty {
            Section("Pending restores") {
                ForEach(session.pending, id: \.identity.operationID) { intent in
                    let operation = intent.identity.operationID
                    Button {
                        clear()
                        pending = operation
                    } label: {
                        HStack {
                            if operation == pending { Image(systemName: "checkmark") }
                            Text(verbatim: operation.uuidString).font(Font.allo(.footnote).monospacedDigit())
                        }
                    }.disabled(!session.canResume(operationID: operation))
                }
            }
        }
    }

    @ViewBuilder private func details(_ review: NativeReviewedLocalRestore) -> some View {
        Section("Review private copies") {
            Text(review.archive.capturedAt, format: .dateTime.year().month().day().hour().minute())
            ForEach(review.destinations, id: \.book.spaceID) { destination in
                Text(verbatim: destination.book.name).font(Font.allo(.body, weight: .medium))
                if let snapshot = review.archive.books.first(where: {
                    $0.source.basis.spaceID == destination.sourceSpaceID
                }) {
                    MacArchiveFacts(snapshot: snapshot)
                }
            }
            Text("Restore creates private copies. Your current spaces stay in place.")
            if session.unknown {
                Button("Check original") { Task { await session.checkOriginalResult() } }
            } else {
                Toggle("I have checked the copies", isOn: $confirmed)
                Button("Restore copies") {
                    Task {
                        if await session.accept(), let accepted = session.accepted {
                            ledger.books = accepted.registry.books
                        }
                    }
                }.disabled(!confirmed)
            }
        }
    }

    private func choose() async {
        choosing = true
        defer { choosing = false }
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard await panel.begin() == .OK, let url = panel.url, url.isFileURL, session.canDisclose else { return }
        clear()
        file = url
    }

    private func prepare() {
        guard available else { return }
        let recovery = code
        code = ""
        Task {
            if let pending {
                await session.resume(operationID: pending, recoveryText: recovery)
            } else if let file {
                await session.prepare(atURL: file, recoveryText: recovery, name: name)
            }
        }
    }

    private func open() {
        guard available else { return }
        busy = true
        ledger.busy = true
        Task {
            defer { ledger.busy = false; busy = false }
            await session.openAccepted()
        }
    }

    private func clear() {
        pending = nil
        file = nil
        name = ""
        code = ""
        confirmed = false
    }
}
