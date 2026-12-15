import AppKit
import Combine
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacPage: String, Hashable {
    case overview, transactions, review
}

struct MacLedgerWindow: View {
    let ledger: MacLedger
    @Binding var hidden: Bool
    @Binding var mask: Bool
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var active = false
    @SceneStorage("bookPage") private var page = MacPage.overview
    @State private var entering = false
    @Environment(\.undoManager) private var undoManager
    @State private var history = MacRecordHistory()
    @State private var inspector = false
    @State private var query = NativeTransactionQuery()
    @State private var selection: Set<EntityID<LedgerEvent>> = []
    @State private var drafts = MacWindowDrafts()
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var amountsHidden
    @FocusState private var searching: Bool

    private var editor: NativeEntrySession? { ledger.entries[windowID] }
    private var hasDraft: Bool { editor != nil || !ledger.entries.retained.isEmpty }
    private var selected: LedgerEvent? {
        guard page == .transactions, selection.count == 1, let id = selection.first else { return nil }
        return ledger.read?.ledger.event(id: id)
    }
    @State private var windowID = UUID()
    private var showingSync: Bool { ledger.syncPanel == windowID }
    @State private var showingAgents = false
    @State private var showingHistory = false
    @State private var selectedUnit: EntityID<AccountUnit>?

    var body: some View {
        commandWindow
            .onAppear {
                active = NSApp.isActive
                ledger.monitoring.openWindow(windowID, ledger: ledger)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                active = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
                active = false
            }
            .onChange(of: ledger.read?.basis.storeID) { _, _ in
                entering = false
                inspector = false
                selectedUnit = nil
                selection = []
                query = .init()
            }
            .onDisappear {
                ledger.monitoring.closeWindow(windowID, ledger: ledger)
                Task { await ledger.entries.close(windowID) }
            }
            .onReceive(
                NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(
                    on: DispatchQueue.main)
            ) { _ in
                lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .onChange(of: syncSchedule, initial: true) { _, next in
                ledger.monitoring.scheduleSync(next, lowPower: lowPower, ledger: ledger)
            }
    }

    private var commandWindow: some View {
        surface
            .toolbar { ToolbarItemGroup { tools } }
            .modifier(
                MacSelectionActions(
                    ledger: ledger, history: history, available: !showingPanel && page == .transactions && !entering,
                    covered: covered, selection: $selection)
            )
            .focusedSceneValue(
                \.macExpenseEntry,
                canEnter ? Binding(get: { hasDraft }, set: { if $0 { begin() } }) : nil
            )
            .focusedSceneValue(\.macNavigation, covered || showingPanel ? nil : $page)
            .focusedSceneValue(\.macInspector, covered || showingPanel ? nil : $inspector)
            .focusedSceneValue(
                \.macEdit,
                canEdit ? Binding(get: { false }, set: { _ in if let selected { begin(.edit(selected)) } }) : nil
            )
            .focusedSceneValue(
                \.macSearch,
                covered || showingPanel
                    ? nil
                    : Binding(
                        get: { false },
                        set: { _ in
                            page = .transactions
                            Task {
                                await Task.yield(); searching = true
                            }
                        }))
    }

    private var surface: some View {
        ZStack {
            if !showingPanel {
                content
                    .opacity(covered ? 0 : 1)
                    .accessibilityHidden(covered)
                    .disabled(covered)
            }
            if showingSync { panel(MacBookSyncView(ledger: ledger, covered: covered) { ledger.syncPanel = nil }) }
            if showingAgents { panel(MacAgentAccessView(ledger: ledger) { showingAgents = false }) }
            if showingHistory { panel(MacHistoryImportView(ledger: ledger) { showingHistory = false }) }
            if covered {
                VStack(spacing: 16) {
                    Label("Veyrandi", systemImage: "eye.slash")
                        .font(.title)
                    if active && hidden {
                        Button("Show book") {
                            Task {
                                if await MacOwnerCheck.passes(String(localized: "show the book")) { hidden = false }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
            }
        }
    }

}

extension MacLedgerWindow {
    @ViewBuilder private var tools: some View {
        if !covered {
            if !entryUnits.isEmpty || hasDraft {
                Button(
                    hasDraft ? LocalizedStringKey("Resume record") : "Add", systemImage: hasDraft ? "pencil" : "plus"
                ) {
                    begin()
                }
                .disabled(!canEnter)
                if !ledger.entries.retained.isEmpty && editor == nil {
                    draftMenu
                }
            }
            if page == .transactions && !showingPanel {
                Button("Inspector", systemImage: "sidebar.right") { inspector.toggle() }
            }
            if ledger.read != nil && !showingPanel && !entering {
                Button("iCloud sync", systemImage: "icloud") { ledger.syncPanel = windowID }
                    .accessibilityIdentifier("mac.sync.open")
                Button("Agent access", systemImage: "terminal") { showingAgents = true }
                if page == .review {
                    Button("Import history…", systemImage: "clock.arrow.circlepath") { showingHistory = true }
                        .accessibilityIdentifier("historyEntry")
                }
            }
            Button(
                amountsHidden ? LocalizedStringKey("Show amounts") : "Hide amounts",
                systemImage: amountsHidden ? "eye" : "eye.slash"
            ) { mask.toggle() }
            Button("Hide book", systemImage: "lock") { hidden = true }
        }
    }
    private var draftMenu: some View {
        Menu("Drafts", systemImage: "doc.on.doc") {
            Button("Add record") { begin(.new(.expense, entryUnits.first)) }
            ForEach(ledger.entries.retained, id: \.id) { draft in
                Button {
                    begin(.resume(draft))
                } label: {
                    MacFinancialDateText(day: draft.date)
                    if !amountsHidden { Text(verbatim: draft.note) }
                }
            }
        }
        .disabled(!canEnter)
    }

    private var syncSchedule: NativeSyncSchedule.Foreground {
        .init(active: active, enabled: ledger.status.enabled, lowPower: lowPower)
    }

    private var canEnter: Bool {
        !covered && !amountsHidden && !showingPanel && !entering && ledger.canSave && (!entryUnits.isEmpty || hasDraft)
    }

    private var canEdit: Bool { canEnter && editor == nil && selected?.isEditableInEntryForm == true }

    private func begin(_ intent: MacWindowEntries.Intent? = nil) {
        guard canEnter else { return }
        let source = entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first
        let action =
            intent ?? ledger.entries.retained.first.map(MacWindowEntries.Intent.resume) ?? .new(.expense, source)
        Task {
            if editor == nil { await ledger.entries.begin(action, in: windowID, locale: locale) }
            if editor != nil { entering = true; inspector = true }
        }
    }

}

extension MacLedgerWindow {
    private func finish(_ saved: Bool, next: NativeEntryKind?) {
        Task {
            if saved, let draft = editor?.draft { history.register(draft, ledger: ledger, manager: undoManager) }
            await ledger.entries.close(windowID)
            entering = false
            inspector = false
            if saved { page = .transactions }
            if let next { begin(.new(next, entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first)) }
        }
    }

    private var showingPanel: Bool { showingSync || showingAgents || showingHistory }

    private func panel(_ view: some View) -> some View {
        view.id(ledger.read?.ledger.spaceID)
            .background(.background)
            .opacity(covered ? 0 : 1)
            .accessibilityHidden(covered)
            .disabled(covered)
    }

    private var entryUnits: [AccountUnit] {
        guard let book = ledger.read?.ledger else { return [] }
        let accounts = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        return book.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
    }

    private var covered: Bool { hidden || !active }

    @ViewBuilder private var content: some View {
        if let read = ledger.read {
            let book = read.ledger
            NavigationSplitView {
                List(selection: Binding<MacPage?>(get: { page }, set: { if let value = $0 { page = value } })) {
                    if ledger.books.count > 1 {
                        Picker(
                            "Book",
                            selection: Binding(
                                get: { book.spaceID },
                                set: { id in
                                    Task { await ledger.select(id) }
                                })
                        ) {
                            ForEach(ledger.books, id: \.spaceID) { item in
                                Text(verbatim: item.name).tag(item.spaceID)
                            }
                        }.disabled(ledger.changingBook || ledger.retentionUnknown)
                    }
                    if ledger.books.count == 1, let book = ledger.books.first {
                        Text(verbatim: book.name).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Label("Overview", systemImage: "square.grid.2x2").tag(MacPage.overview)
                    Label("Transactions", systemImage: "list.bullet").tag(MacPage.transactions)
                    Section {
                        Label("Review", systemImage: "checklist").badge(ledger.waitingProposals).tag(MacPage.review)
                    }
                }
                .navigationSplitViewColumnWidth(min: 160, ideal: 195, max: 260)
            } detail: {
                VStack(spacing: 0) {
                    if ledger.bookReadFailed || ledger.entries.unavailable {
                        HStack {
                            Text(
                                ledger.bookReadFailed
                                    ? LocalizedStringKey("The book may be out of date.") : "Drafts unavailable")
                            Button("Retry") {
                                Task {
                                    await ledger.reload(); await ledger.entries.refresh()
                                }
                            }
                            .disabled(ledger.changingBook)
                        }.padding()
                    }
                    if let pending = ledger.pendingEntry {
                        MacEntryRecovery(ledger: ledger, entry: pending)
                    } else if page == .review {
                        MacAgentReviewView(ledger: ledger).id(book.spaceID)
                    } else if page == .transactions {
                        MacTransactions(
                            read: read, query: $query, selection: $selection,
                            edit: { begin(.edit($0)) }, editable: canEnter && editor == nil
                        )
                        .id(read.basis.storeID)
                        .searchable(text: $query.text, placement: .toolbar)
                        .searchFocused($searching)
                    } else {
                        accountPage(book, store: read.basis.storeID)
                    }
                }
                .background { MacLight().ignoresSafeArea() }
                .inspector(isPresented: $inspector) {
                    details(book)
                        .inspectorColumnWidth(min: 308, ideal: 350, max: 440)
                        .background { MacLight().ignoresSafeArea() }
                }
            }
            .onChange(of: page) { _, _ in
                entering = false; inspector = false
            }
            .onChange(of: inspector) { _, shown in if !shown { entering = false } }
            .onChange(of: selection) { _, ids in if ids.count == 1 { inspector = true } }
        } else if ledger.openFailed {
            ContentUnavailableView {
                Label("Could not open the book", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("Retry") { Task { await ledger.open() } }
            }
        } else {
            ProgressView("Opening book")
        }
    }
}

extension MacLedgerWindow {
    @ViewBuilder private func accountPage(_ book: LedgerBook, store: UUID) -> some View {
        let units = entryUnits
        let input = Binding(get: { drafts[store] }, set: { drafts[store] = $0 })
        if let unit = units.first(where: { $0.id == selectedUnit }) ?? units.first,
            let account = book.accounts.first(where: { $0.id == unit.account.id })
        {
            VStack(spacing: 0) {
                if units.count > 1 {
                    Picker("Account", selection: Binding(get: { unit.id }, set: { selectedUnit = $0 })) {
                        ForEach(units, id: \.id) { item in accountLabel(item, in: book).tag(item.id) }
                    }
                    .padding(.horizontal)
                }
                MacOverview(book: book, unit: unit, account: account, showingHistory: $showingHistory)
            }
        } else if book.accounts.isEmpty && (!ledger.status.enabled || ledger.status.lastSync != nil) {
            MacEntryForm(ledger: ledger, input: input) { drafts.finish(in: store) }
        } else if book.accounts.isEmpty {
            Button("Sync now") { Task { await ledger.sync() } }
        } else {
            Button("Transactions") { page = .transactions }
        }
    }

    @ViewBuilder private func details(_ book: LedgerBook) -> some View {
        if entering, let editor {
            MacRecordForm(ledger: ledger, entry: editor, book: book, units: entryUnits, finish: finish)
        } else if let selected {
            let row = MacTransaction(selected, book: book, names: MacJournalNames(book))
            Form {
                Section {
                    MacTransactionAmounts(row: row)
                    LabeledContent("Record type", value: row.kind)
                    LabeledContent("Account", value: row.account)
                    if !amountsHidden && !row.category.isEmpty { LabeledContent("Category", value: row.category) }
                    LabeledContent("Date") { MacFinancialDateText(day: row.date) }
                    if let note = selected.content.note { LabeledContent("Note", value: note) }
                }
                Button("Edit") { begin(.edit(selected)) }.disabled(!canEdit)
                Button("Duplicate") { begin(.duplicate(selected)) }.disabled(!canEdit)
            }.formStyle(.grouped).scrollContentBackground(.hidden)
        } else {
            Color.clear.accessibilityHidden(true)
        }
    }

    private func accountLabel(_ unit: AccountUnit, in book: LedgerBook) -> Text {
        let name = book.accounts.first { $0.id == unit.account.id }?.name ?? ""
        return Text(verbatim: name + " · " + unit.currency.code)
    }

}
