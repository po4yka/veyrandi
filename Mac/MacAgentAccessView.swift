import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct MacAgentAccessView: View {
    let ledger: MacLedger
    let close: () -> Void
    @State private var grants: [NativePersonalAPIGrant] = []
    @State private var name = ""
    @State private var scope = NativePersonalAPIScope.readAndPropose
    @State private var days = 30
    @State private var issued: NativePersonalAPIIssued?
    @State private var revoking: NativePersonalAPIGrant?
    @State private var failed = false

    private var book: UUID? { ledger.read?.ledger.spaceID.rawValue }
    private var store: NativePersonalAPIStore? { ledger.agentRoot.map(MacAgentFiles.grants(root:)) }

    var body: some View {
        Form {
            Section {
                if let issued {
                    token(issued)
                } else {
                    ForEach(grants) { row($0) }
                    newGrant
                }
            } header: {
                Label("Agent access", systemImage: "terminal").font(.title2.bold())
            }
            if issued == nil {
                Button("Done", action: close).keyboardShortcut(.cancelAction)
            }
        }
        .formStyle(.grouped)
        .task {
            load()
            if let root = ledger.agentRoot {
                do { try await MacAgentFiles.proposals(root: root).cleanUp(at: Date()) } catch { failed = true }
            }
        }
        .confirmationDialog(
            "Revoke this token?", isPresented: Binding(get: { revoking != nil }, set: { if !$0 { revoking = nil } }),
            presenting: revoking
        ) { grant in
            Button("Revoke", role: .destructive) { Task { await revoke(grant) } }
        } message: { _ in
            Text("The agent loses access at its next request. Its changes that wait for review are rejected.")
        }
    }

    @ViewBuilder private var newGrant: some View {
        TextField("Name", text: $name).accessibilityIdentifier("agentName")
        Picker("Level", selection: $scope) {
            Text("Read").tag(NativePersonalAPIScope.read)
            Text("Propose").tag(NativePersonalAPIScope.readAndPropose)
            Text("Edit").tag(NativePersonalAPIScope.readAndEdit)
        }
        .accessibilityIdentifier("agentLevel")
        Text(meaning(scope)).accessibilityIdentifier("agentLevelMeaning")
        Picker("Expires after", selection: $days) {
            Text("30 days").tag(30)
            Text("90 days").tag(90)
            Text("1 year").tag(365)
        }
        Text("The agent sends what it reads from this book to its model provider.")
            .accessibilityIdentifier("agentDisclosure")
        if failed { Text("Agent access could not be updated.") }
        Button("Make token") { issue() }
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || book == nil)
            .accessibilityIdentifier("agentMake")
    }

    @ViewBuilder private func token(_ issued: NativePersonalAPIIssued) -> some View {
        Text("This token shows only now.")
        Text(verbatim: issued.token).font(.body.monospaced()).textSelection(.enabled)
            .accessibilityIdentifier("agentToken")
        command("Claude Code", text: claude(issued.token), identifier: "agentCommandClaude")
        command("Codex", text: codex(issued.token), identifier: "agentCommandCodex")
        Button("Done") {
            self.issued = nil
            load()
        }
        .keyboardShortcut(.defaultAction)
    }

    private func command(_ client: String, text: String, identifier: String) -> some View {
        LabeledContent {
            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                NSPasteboard.general.setString("", forType: .init("org.nspasteboard.ConcealedType"))
            }
            .accessibilityLabel(Text("Copy the command for \(client)"))
            .accessibilityInputLabels([Text("Copy"), Text("Copy the command for \(client)")])
        } label: {
            Text(verbatim: client)
            Text(verbatim: text).font(.caption.monospaced()).textSelection(.enabled)
                .accessibilityIdentifier(identifier)
        }
    }

    private func row(_ grant: NativePersonalAPIGrant) -> some View {
        LabeledContent {
            if grant.revokedAt == nil, grant.expiresAt > Date() {
                Button("Revoke", role: .destructive) { revoking = grant }
            }
        } label: {
            Text(verbatim: grant.name)
            Text(level(grant.scope))
            Text(state(grant))
            if let used = store?.lastUse(grant.id) {
                Text("Last request \(used, format: .dateTime.day().month().hour().minute())")
            }
        }
        .accessibilityIdentifier("agentGrant")
    }

    private func level(_ scope: NativePersonalAPIScope) -> LocalizedStringKey {
        switch scope {
        case .read, .readAndAdd: "Read"
        case .readAndPropose: "Propose"
        case .readAndEdit: "Edit"
        }
    }

    private func meaning(_ scope: NativePersonalAPIScope) -> LocalizedStringKey {
        switch scope {
        case .read, .readAndAdd: "The agent reads this book and cannot change it."
        case .readAndPropose: "Each change waits for your review in Veyrandi."
        case .readAndEdit: "Changes of up to 20 entries apply at once. Larger changes wait for your review."
        }
    }

    private func state(_ grant: NativePersonalAPIGrant) -> LocalizedStringKey {
        if grant.revokedAt != nil { return "Revoked" }
        if grant.expiresAt <= Date() { return "Expired" }
        return "Expires \(grant.expiresAt, format: .dateTime.day().month().year())"
    }

    private func claude(_ token: String) -> String {
        "claude mcp add --transport stdio veyrandi --env \(NativeAgentAccess.tokenVariable)=\(token) -- "
            + "\"\(Bundle.main.executablePath ?? "")\" mcp"
    }

    private func codex(_ token: String) -> String {
        "codex mcp add veyrandi --env \(NativeAgentAccess.tokenVariable)=\(token) -- "
            + "\"\(Bundle.main.executablePath ?? "")\" mcp"
    }

    private func load() {
        grants = store?.grants().filter { $0.book == book } ?? []
    }

    private func issue() {
        guard let store, let book else { return }
        do {
            issued = try store.issue(name: name, scope: scope, lifetime: .days(days), book: book, at: Date())
            name = ""
            scope = .readAndPropose
            failed = false
        } catch {
            failed = true
        }
    }

    private func revoke(_ grant: NativePersonalAPIGrant) async {
        guard let root = ledger.agentRoot else { return }
        do {
            try await MacAgentFiles.proposals(root: root).revoke(grant: grant.id, at: Date())
            failed = false
        } catch {
            failed = true
        }
        load()
        await ledger.refreshProposals()
    }
}
