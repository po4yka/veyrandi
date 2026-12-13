import AppKit
import Combine
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

private enum MacPage: Hashable {
    case overview, journal, review
}

struct MacLedgerWindow: View {
    let ledger: MacLedger
    @Binding var hidden: Bool
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var active = false
    @State private var page: MacPage? = .overview
    @State private var enteringExpense = false

    @State private var drafts = MacWindowDrafts()
    private var hasDraft: Bool {
        guard let store = ledger.read?.basis.storeID else { return false }
        return drafts[store].hasExpenseDraft
    }
    @State private var windowID = UUID()
    private var showingSync: Bool { ledger.syncPanel == windowID }
    @State private var showingAgents = false
    @State private var showingHistory = false
    @State private var selectedUnit: EntityID<AccountUnit>?

    var body: some View {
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
        .toolbar {
            if !covered {
                if !entryUnits.isEmpty || hasDraft {
                    Button(
                        hasDraft ? LocalizedStringKey("Resume expense") : "New expense",
                        systemImage: hasDraft ? "pencil" : "plus"
                    ) { beginExpense() }
                    .disabled(!canEnterExpense)
                }
                if ledger.read != nil && !showingPanel && !enteringExpense {
                    Button("iCloud sync", systemImage: "icloud") { ledger.syncPanel = windowID }
                        .accessibilityIdentifier("mac.sync.open")
                    Button("Agent access", systemImage: "terminal") { showingAgents = true }
                    if page == .review {
                        Button("Import history…", systemImage: "clock.arrow.circlepath") { showingHistory = true }
                            .accessibilityIdentifier("historyEntry")
                    }
                }
                Button("Hide book", systemImage: "eye.slash") { hidden = true }
            }
        }
        .focusedSceneValue(
            \.macExpenseEntry,
            canEnterExpense ? Binding(get: { hasDraft }, set: { if $0 { beginExpense() } }) : nil
        )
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
        .onChange(of: ledger.read?.basis.storeID) { _, next in
            let input = next.map { drafts[$0] }
            enteringExpense = input?.failed == true && input?.source != nil
            selectedUnit = input?.source?.id
        }
        .onDisappear { ledger.monitoring.closeWindow(windowID, ledger: ledger) }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main)
        ) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: syncSchedule, initial: true) { _, next in
            ledger.monitoring.scheduleSync(next, lowPower: lowPower, ledger: ledger)
        }
    }

    private var syncSchedule: NativeSyncSchedule.Foreground {
        .init(active: active, enabled: ledger.status.enabled, lowPower: lowPower)
    }

    private func beginExpense() {
        guard canEnterExpense, let store = ledger.read?.basis.storeID else { return }
        let units = entryUnits
        drafts[store].beginExpense(from: units.first { $0.id == selectedUnit } ?? units.first)
        enteringExpense = true
    }

    private var canEnterExpense: Bool {
        !covered && !showingPanel && !enteringExpense && !ledger.busy && ledger.pendingEntry == nil
            && (!entryUnits.isEmpty || hasDraft)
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
                List(selection: $page) {
                    Label("Overview", systemImage: "chart.bar").tag(MacPage.overview)
                    Label("Journal", systemImage: "list.bullet").tag(MacPage.journal)
                    Label("Review", systemImage: "checklist").badge(ledger.waitingProposals).tag(MacPage.review)
                }
                .navigationSplitViewColumnWidth(min: 150, ideal: 180, max: 260)
            } detail: {
                if let pending = ledger.pendingEntry {
                    MacEntryRecovery(ledger: ledger, entry: pending)
                } else if page == .review && !enteringExpense {
                    MacAgentReviewView(ledger: ledger).id(book.spaceID)
                } else if page == .journal && !enteringExpense {
                    journal(book)
                } else {
                    accountPage(book, store: read.basis.storeID)
                }
            }
            .onChange(of: page) { _, _ in enteringExpense = false }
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
        if enteringExpense, let source = drafts[store].source {
            let available = drafts[store].availableSource(in: units)
            VStack(spacing: 0) {
                if units.isEmpty {
                    Text("No accounts available").foregroundStyle(.secondary)
                } else if units.count > 1 || available == nil {
                    Picker(
                        "Account",
                        selection: Binding(
                            get: { available?.id },
                            set: { id in
                                if let unit = units.first(where: { $0.id == id }) {
                                    selectedUnit = unit.id
                                    drafts[store].source = unit
                                }
                            })
                    ) {
                        if available == nil { Text("Choose an account").tag(Optional<EntityID<AccountUnit>>.none) }
                        ForEach(units, id: \.id) { item in accountLabel(item, in: book).tag(Optional(item.id)) }
                    }
                    .padding(.horizontal)
                }
                MacEntryForm(
                    ledger: ledger, unit: source, input: input, sourceAvailable: available != nil,
                    finish: { finishExpense($0, in: store) })
            }
        } else if let unit = units.first(where: { $0.id == selectedUnit }) ?? units.first,
            let account = book.accounts.first(where: { $0.id == unit.account.id })
        {
            VStack(spacing: 0) {
                if units.count > 1 {
                    Picker("Account", selection: Binding(get: { unit.id }, set: { selectedUnit = $0 })) {
                        ForEach(units, id: \.id) { item in accountLabel(item, in: book).tag(item.id) }
                    }
                    .padding(.horizontal)
                }
                overview(book, unit: unit, account: account)
            }
        } else if book.accounts.isEmpty && (!ledger.status.enabled || ledger.status.lastSync != nil) {
            MacEntryForm(ledger: ledger, unit: nil, input: input) { _ in drafts.finish(in: store) }
        } else if book.accounts.isEmpty {
            Button("Sync now") { Task { await ledger.sync() } }
        } else {
            Button("Journal") { page = .journal }
        }
    }

    private func finishExpense(_ saved: Bool, in store: UUID) {
        drafts.finish(in: store)
        guard ledger.read?.basis.storeID == store else { return }
        enteringExpense = false
        if saved { page = .journal }
    }

    private func accountLabel(_ unit: AccountUnit, in book: LedgerBook) -> Text {
        let name = book.accounts.first { $0.id == unit.account.id }?.name ?? ""
        return Text(verbatim: name + " · " + unit.currency.code)
    }

    private func overview(_ book: LedgerBook, unit: AccountUnit, account: Account) -> some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 10) {
                Text(account.name).font(.title2)
                Text(context.date, format: .dateTime.day().month(.wide).year())
                    .foregroundStyle(.secondary)
                if let amount = anchoredBalance(book, unit: unit, at: context.date) {
                    MacMoneyText(money: amount)
                        .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                        .accessibilityIdentifier("accountBalance")
                } else {
                    Text("Balance unavailable")
                }
                if !book.events.contains(where: { $0.metadata.state.hasFinancialEffect }) {
                    Button("Import history…") { showingHistory = true }
                        .padding(.top, 16)
                        .accessibilityIdentifier("historyOffer")
                }
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .navigationTitle("Overview")
    }

    private func anchoredBalance(_ book: LedgerBook, unit: AccountUnit, at date: Date) -> Money? {
        do {
            guard let day = try DomainTimeZone.day(of: date, in: TimeZone.current) else { return nil }
            let balance = try book.balance(for: .init(spaceID: book.spaceID, id: unit.id), asOf: day)
            guard case .anchored(let amount) = balance.basis else { return nil }
            return amount
        } catch {
            NativeFailureLog.record("mac overview balance", error)
            return nil
        }
    }

    @ViewBuilder private func journal(_ book: LedgerBook) -> some View {
        let events = JournalAmounts.expenseEvents(in: book.events)
        let names = MacJournalNames(book)
        Group {
            if events.isEmpty {
                ContentUnavailableView("No expenses", systemImage: "list.bullet")
            } else {
                List(events, id: \.id) { event in
                    HStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 4) {
                            if let note = event.content.annotations.note {
                                Text(verbatim: note)
                            } else {
                                Text("Expense")
                            }
                            let detail = names.detail(event)
                            if !detail.isEmpty { Text(verbatim: detail).font(.subheadline) }
                            MacFinancialDateText(day: event.dates.financialDate)
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                        let amounts = JournalAmounts.expenses(in: event.components)
                        VStack(alignment: .trailing) {
                            ForEach(Array(amounts.enumerated()), id: \.offset) { _, amount in
                                MacMoneyText(money: amount)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Journal")
    }
}

struct MacMoneyText: View {
    let money: Money
    @Environment(\.locale) private var locale

    var body: some View {
        let style = Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
            .presentation(.isoCode).precision(.fractionLength(money.currency.minorUnits))
        Text(verbatim: money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "−"))
            .monospacedDigit()
    }
}
