import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

struct MacAgentAccessView<Connections: View>: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let connections: Connections
    var close: (() -> Void)?
    @State private var grants: [NativePersonalAPIGrant] = []
    @State private var lastUse: [UUID: Date] = [:]
    @State private var name = ""
    @State private var scope = NativePersonalAPIScope.readAndPropose
    @State private var days = 30
    @State private var issued: NativePersonalAPIIssued?
    @State private var revoking: NativePersonalAPIGrant?
    @State private var failed = false
    @State private var replacing = false
    @State private var request: MacAgentGrantRequest?
    @State private var lockedAccess = false
    @State private var changingLockedAccess = false

    private var book: UUID? { ledger.read?.ledger.spaceID.rawValue }
    private var store: NativePersonalAPIStore? { ledger.agentRoot.map(MacAgentFiles.grants(root:)) }

    var body: some View {
        Form {
            if issued == nil { connections }
            Section {
                if let issued {
                    token(issued)
                } else {
                    ForEach(grants) { row($0) }
                    newGrant
                }
            } header: {
                Label("Agent access", systemImage: "terminal").font(Font.allo(.body, weight: .medium))
            }
            if issued == nil {
                Section { lockedAccessToggle }
                if let close { Button("Done", action: close).keyboardShortcut(.cancelAction) }
            }
        }
        .formStyle(.grouped)
        .onDisappear { issued = nil }
        .task {
            await load()
            if let root = ledger.agentRoot {
                do { try await MacAgentFiles.proposals(root: root).cleanUp(at: Date()) } catch { failed = true }
            }
        }
        .task(id: request) {
            if let request { await issue(request) }
        }
        .confirmationDialog("Replace the token file?", isPresented: $replacing) {
            Button("Replace tokens", role: .destructive) { beginIssue(replacingUnreadable: true) }
        } message: {
            Text("The token file cannot be read. Continue to make a new token and revoke the earlier tokens.")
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
        Button("Make token") {
            beginIssue()
        }
        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || book == nil || request != nil)
        .accessibilityIdentifier("agentMake")
    }

    @ViewBuilder private var lockedAccessToggle: some View {
        Toggle(
            isOn: Binding(get: { lockedAccess }, set: { allowed in Task { await allowLockedAccess(allowed) } })
        ) {
            Text("Work while the Mac is locked")
            Text("The access and review files stay readable while the screen is locked.")
        }
        .disabled(changingLockedAccess || ledger.agentRoot == nil)
        .accessibilityIdentifier("agentLockedAccess")
    }

    @ViewBuilder private func token(_ issued: NativePersonalAPIIssued) -> some View {
        MacAgentConnect(issued: issued)
        Button("Done") {
            self.issued = nil
            Task { await load() }
        }
        .keyboardShortcut(.defaultAction)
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
            if let used = lastUse[grant.id] {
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
        case .readAndEdit:
            "Changes of up to 20 entries apply at once, up to 100 entries in an hour. Others wait for your review."
        }
    }

    private func state(_ grant: NativePersonalAPIGrant) -> LocalizedStringKey {
        if grant.revokedAt != nil { return "Revoked" }
        if grant.expiresAt <= Date() { return "Expired" }
        return "Expires \(grant.expiresAt, format: .dateTime.day().month().year())"
    }

}

extension MacAgentAccessView {
    private func load() async {
        if let root = ledger.agentRoot { lockedAccess = MacAgentFiles.lockedAccess(root: root).isAllowed }
        guard let store, let book else { return }
        do {
            let snapshot = try await MacAgentAccessWork.snapshot(store, book: book)
            guard !Task.isCancelled, book == self.book else { return }
            (grants, lastUse) = snapshot
        } catch {
            failed = true
        }
    }

    private func beginIssue(replacingUnreadable: Bool = false) {
        guard let book else { return }
        request = MacAgentGrantRequest(
            book: book, name: name, scope: scope, days: days, replacingUnreadable: replacingUnreadable)
    }

    private func issue(_ request: MacAgentGrantRequest) async {
        defer { self.request = nil }
        do {
            guard let next = try await request.confirmed(for: ledger, in: locale) else { return }
            issued = next
            name = ""
            scope = .readAndPropose
            failed = false
        } catch NativeAutomationSealError.invalid {
            if !Task.isCancelled { replacing = true }
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }

    private func revoke(_ grant: NativePersonalAPIGrant) async {
        guard let root = ledger.agentRoot else { return }
        do {
            try await MacAgentFiles.imports(root: root).revoke(
                grant, proposals: MacAgentFiles.proposals(root: root), at: Date())
            try await MacAgentAccessWork.removeRegistration(grant.id)
            failed = false
        } catch {
            failed = true
        }
        await load()
        await ledger.refreshProposals()
    }

    private func allowLockedAccess(_ allowed: Bool) async {
        guard let root = ledger.agentRoot, !changingLockedAccess else { return }
        changingLockedAccess = true
        defer { changingLockedAccess = false }
        if allowed {
            guard await MacOwnerCheck.passes("let agents work while the Mac is locked", in: locale) else {
                return
            }
        }
        let access = MacAgentFiles.lockedAccess(root: root)
        do {
            try await MacAgentAccessWork.allow(allowed, in: access)
            failed = false
        } catch {
            failed = true
        }
        lockedAccess = access.isAllowed
    }
}

private enum MacAgentAccessWork {
    @concurrent static func snapshot(_ store: NativePersonalAPIStore, book: UUID) async throws
        -> ([NativePersonalAPIGrant], [UUID: Date])
    {
        let grants = try store.readGrants().filter { $0.book == book }
        let use = grants.compactMap { grant in store.lastUse(grant.id).map { (grant.id, $0) } }
        return (grants, Dictionary(uniqueKeysWithValues: use))
    }

    @concurrent static func allow(_ allowed: Bool, in access: NativeAgentLockedAccess) async throws {
        try access.allow(allowed)
    }

    @concurrent static func removeRegistration(_ grant: UUID) async throws {
        #if DEBUG
            if ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] != nil { return }
        #endif
        try NativeAutomationKeychain.device.removeRegistration(for: grant)
    }
}

struct MacAgentGrantRequest: Equatable, Sendable {
    let book: UUID
    let name: String
    let scope: NativePersonalAPIScope
    let days: Int
    let replacingUnreadable: Bool

    @MainActor func confirmed(for ledger: MacLedger, in locale: Locale) async throws -> NativePersonalAPIIssued? {
        guard let root = ledger.agentRoot, book == ledger.read?.ledger.spaceID.rawValue,
            await MacOwnerCheck.passes("make an agent token", in: locale),
            !Task.isCancelled, book == ledger.read?.ledger.spaceID.rawValue
        else { return nil }
        let store = MacAgentFiles.grants(root: root)
        let next = try await issue(in: store)
        guard !Task.isCancelled, book == ledger.read?.ledger.spaceID.rawValue else {
            try await Self.discard(store, next: next)
            return nil
        }
        return next
    }

    @concurrent private func issue(in store: NativePersonalAPIStore) async throws -> NativePersonalAPIIssued {
        try Task.checkCancellation()
        if replacingUnreadable {
            return try store.replaceUnreadable(name: name, scope: scope, lifetime: .days(days), book: book, at: Date())
        }
        return try store.issue(name: name, scope: scope, lifetime: .days(days), book: book, at: Date())
    }

    @concurrent private static func discard(
        _ store: NativePersonalAPIStore, next: NativePersonalAPIIssued
    ) async throws {
        try store.revoke(next.grant.id, at: Date())
    }
}

extension MacAgentAccessView where Connections == EmptyView {
    init(ledger: MacLedger, close: @escaping () -> Void) {
        self.init(ledger: ledger, connections: EmptyView(), close: close)
    }
}
