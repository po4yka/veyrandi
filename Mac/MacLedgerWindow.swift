import AppKit
import Combine
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacLedgerWindow: View {
    let ledger: MacLedger
    @Binding var hidden: Bool
    @Binding var mask: Bool
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var active = false
    @SceneStorage("bookPage") var page = MacPage.overview
    @State var entering = false
    @State var addingAccount = false
    @State var planKind = MacPlanKind.payment
    @State var planID: String?
    @State var planEdit: FinancialEngineRead?
    @State var report: MacReport?
    @State var reportFailed = false
    @SceneStorage("reportMonth") var reportMonth = 0
    @SceneStorage("transactionsMonth") var transactionsMonth = 0
    @Environment(\.undoManager) private var undoManager
    @State private var history = MacRecordHistory()
    @State var visibleRecords = MacRecordHistory.IDs()
    @State var inspector = false
    @State var query = NativeTransactionQuery()
    @State var selection: Set<EntityID<LedgerEvent>> = []
    @State var drafts = MacWindowDrafts()
    @Environment(\.locale) var locale
    @Environment(\.amountsHidden) var amountsHidden
    @FocusState private var searching: Bool

    var editor: NativeEntrySession? { ledger.entries[windowID] }
    private var hasDraft: Bool { editor != nil || !ledger.entries.retained.isEmpty }
    @State var windowID = UUID()
    @Environment(\.openSettings) private var openSettings
    @State private var showingAgents = false
    @State var showingHistory = false
    @State private var importing = false
    @State var catalog = false
    @State private var converter = false
    @State private var capture: MacCaptureStart?
    @State private var droppedFile: URL?
    @State var analyticsSelection = MacAnalyticsSelection()
    @State var capitalSelection = MacCapitalSelection()
    @State var widgetLink: SystemSurfaceLink?
    @State var selectedUnit: EntityID<AccountUnit>?

    var body: some View {
        commandWindow
            .sheet(item: Binding(get: { capitalSelection.edit }, set: { capitalSelection.edit = $0 })) { item in
                MacCapitalSheet(
                    ledger: ledger, edit: item, selection: capitalSelection, active: active, locked: $hidden,
                    mask: $mask
                ).id(item.id)
            }
            .sheet(isPresented: $converter) {
                MacConverter(ledger: ledger).modifier(MacSheetPrivacy())
            }
            .sheet(item: $capture) { request in
                if let source = ledger.session {
                    MacCapture(ledger: ledger, source: source, start: request, account: selectedUnit)
                }
            }
            .modifier(
                MacShortcutReview(
                    ledger: ledger,
                    available: active && !amountsHidden && acceptsNavigation,
                    begin: { begin(.resume($0)) })
            )
            .modifier(MacSpotlight(page: $page, available: acceptsNavigation))
            .onOpenURL { url in
                if acceptsNavigation {
                    widgetLink = SystemSurfaceLink(url: url)
                }
            }
            .onChange(of: widgetTarget, initial: true) { _, _ in followWidgetLink() }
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
                importing = false
                catalog = false
                capture = nil
                droppedFile = nil
                inspector = false
                visibleRecords = []
                selectedUnit = nil
                capitalSelection = MacCapitalSelection()
                analyticsSelection = MacAnalyticsSelection()
                planID = nil
                planEdit = nil
                addingAccount = false
                report = nil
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
}

extension MacLedgerWindow {
    private var ledgerSurface: some View {
        surface
            .toolbar { ToolbarItemGroup { tools } }
            .dropDestination(for: URL.self, isEnabled: acceptsFile) { urls, _ in
                guard acceptsFile, urls.count == 1, let url = urls.first, url.isFileURL else { return }
                if MacCaptureStart.supports(url) {
                    capture = MacCaptureStart(file: url)
                } else {
                    droppedFile = url
                    importing = true
                }
            }
            .modifier(
                MacSelectionActions(
                    ledger: ledger, history: history, available: !showingPanel && page == .transactions && !entering,
                    statementUnit: page == .capital && !showingPanel && !entering && !addingAccount
                        ? selectedUnit : nil,
                    covered: covered, visible: visibleRecords, selection: $selection, hidden: $mask, locked: $hidden)
            )
    }

    private var commandWindow: some View {
        ledgerSurface
            .focusedSceneValue(\.macExpenseEntry, entryCommand)
            .focusedSceneValue(\.macConverter, converterCommand)
            .focusedSceneValue(\.macCatalog, canImport && editor == nil ? $catalog : nil)
            .focusedSceneValue(\.macCapture, canImport && !entryUnits.isEmpty ? $capture : nil)
            .focusedSceneValue(\.macBankImport, canImport ? $importing : nil)
            .focusedSceneValue(\.macNavigation, covered || showingPanel ? nil : $page)
            .focusedSceneValue(\.macInspector, covered || showingPanel ? nil : $inspector)
            .focusedSceneValue(\.macEdit, editCommand)
            .focusedSceneValue(\.macSearch, searchCommand)
    }

    private var converterCommand: Binding<Bool>? {
        guard !covered, !amountsHidden, !showingPanel, capture == nil else { return nil }
        return $converter
    }

    private var entryCommand: Binding<Bool>? {
        guard canEnter else { return nil }
        return Binding(get: { hasDraft }, set: { if $0 { begin() } })
    }

    private var editCommand: Binding<Bool>? {
        guard canEdit, let selected else { return nil }
        return Binding(get: { false }, set: { if $0 { begin(.edit(selected)) } })
    }

    private var searchCommand: Binding<Bool>? {
        guard !covered, !showingPanel else { return nil }
        return Binding(
            get: { false },
            set: { _ in
                page = .transactions
                Task {
                    await Task.yield()
                    searching = true
                }
            })
    }

    private var surface: some View {
        ZStack {
            if !showingPanel {
                content
                    .opacity(covered ? 0 : 1)
                    .accessibilityHidden(covered)
                    .disabled(covered)
            }
            if catalog { panel(MacCatalog(ledger: ledger, use: useCatalog) { catalog = false }) }
            if importing, let source = ledger.session {
                panel(
                    MacBankImport(ledger: ledger, source: source, droppedFile: droppedFile) {
                        importing = false
                        droppedFile = nil
                    })
            }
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
            if !showingPanel && (page == .transactions || page == .capital || page == .planning) {
                Button("Inspector", systemImage: "sidebar.right") { inspector.toggle() }
            }
            if ledger.read != nil && !showingPanel && !entering {
                Button("iCloud sync", systemImage: ledger.syncIcon) {
                    ledger.syncPanel = windowID
                    openSettings()
                }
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
    private var syncSchedule: NativeSyncSchedule.Foreground {
        .init(active: active, enabled: ledger.status.enabled, lowPower: lowPower)
    }

    var canEnter: Bool {
        !covered && !amountsHidden && !showingPanel && !entering && !addingAccount && planEdit == nil && ledger.canSave
            && (!entryUnits.isEmpty || hasDraft)
    }

}

extension MacLedgerWindow {
    func finish(_ saved: Bool, next: NativeEntryKind?) {
        Task {
            if saved, let draft = editor?.draft { history.register(draft, ledger: ledger, manager: undoManager) }
            await ledger.entries.close(windowID)
            entering = false
            inspector = false
            if saved {
                query = .init()
                transactionsMonth = 0
                selection = []
                page = .transactions
            }
            if let next { begin(.new(next, entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first)) }
        }
    }

    private var showingPanel: Bool {
        showingAgents || showingHistory || importing || catalog || converter || capitalSelection.edit != nil
    }
    private var acceptsNavigation: Bool {
        !hidden && !showingPanel && !entering && !addingAccount && planEdit == nil && capture == nil && editor == nil
    }
    private var canImport: Bool { active && acceptsFile }
    private var acceptsFile: Bool {
        capture == nil && !hidden && !amountsHidden && !showingPanel && !entering && !addingAccount && planEdit == nil
            && ledger.canSave && ledger.session != nil
    }

    private func panel(_ view: some View) -> some View {
        view.id(ledger.read?.ledger.spaceID)
            .background(.background)
            .opacity(covered ? 0 : 1)
            .accessibilityHidden(covered)
            .disabled(covered)
    }

    private var covered: Bool { hidden || !active }

    @ViewBuilder private var content: some View {
        if let read = ledger.read {
            let book = read.ledger
            withPageSelection(
                NavigationSplitView {
                    sidebar(book)
                } detail: {
                    VStack(spacing: 0) {
                        if ledger.bookReadFailed || ledger.entries.unavailable
                            || (ledger.retentionUnknown && ledger.pendingEntry == nil)
                        {
                            HStack {
                                Text(
                                    ledger.bookReadFailed || ledger.retentionUnknown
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
                                edit: { begin(.edit($0)) }, editable: canEnter && editor == nil,
                                monthKey: $transactionsMonth, visible: $visibleRecords
                            )
                            .id(read.basis.storeID)
                            .searchable(text: $query.text, placement: .toolbar)
                            .searchFocused($searching)
                        } else {
                            reportPage(read)
                        }
                    }
                    .background { MacLight(mood: mood).ignoresSafeArea() }
                    .inspector(isPresented: $inspector) {
                        details(book)
                            .inspectorColumnWidth(min: 308, ideal: 350, max: 440)
                            .background { MacLight().ignoresSafeArea() }
                    }
                })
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
