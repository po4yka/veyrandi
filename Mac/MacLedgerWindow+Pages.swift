import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension MacLedgerWindow {
    @ViewBuilder func details(_ book: LedgerBook) -> some View {
        if entering, let editor {
            MacRecordForm(ledger: ledger, entry: editor, book: book, units: entryUnits, finish: finish)
                .id(ObjectIdentifier(editor))
        } else if page == .planning, let read = ledger.read {
            if let editing = planEdit {
                planForm(editing)
            } else if let selectedPlan, report?.request.basis == read.basis {
                MacPlanDetail(
                    row: selectedPlan, ledger: ledger, read: read, edit: { startPlan(read, original: selectedPlan) },
                    close: {
                        inspector = false; planID = nil
                    }
                ).id(selectedPlan.id)
            }
        } else if page == .capital, let read = ledger.read {
            if addingAccount {
                setup(read, first: false)
            } else if capitalSelection.kind != .accounts {
                MacPositionInspector(read: read, selection: capitalSelection, ledger: ledger).id(
                    capitalSelection.position)
            } else if let unit = entryUnits.first(where: { $0.id == selectedUnit }),
                let account = book.accounts.first(where: { $0.id == unit.account.id })
            {
                MacAccountDetail(
                    account: account, unit: unit, ledger: ledger, selection: capitalSelection,
                    records: { showAccount(unit) },
                    transfer: { begin(.new(.transfer, unit)) },
                    close: {
                        selectedUnit = nil; inspector = false
                    }
                ).id(unit.id)
            }
        } else if let selected {
            recordDetail(selected, book: book)
        } else {
            Color.clear.accessibilityHidden(true)
        }
    }

    private func startPlan(_ read: FinancialEngineRead, original: MacPlanRow?) {
        let key = MacPlanDraft.Key(kind: planKind, id: original?.id)
        let draft: MacPlanDraft
        if let saved = planDrafts[key], saved.changed {
            saved.resumeCreation(in: read)
            draft = saved
        } else {
            draft = MacPlanDraft(key: key, read: read, original: original)
        }
        planDrafts[key] = draft
        planEdit = draft
        entering = false
        planID = original?.id
        inspector = true
    }

    private func planForm(_ draft: MacPlanDraft) -> some View {
        MacPlanEditor(ledger: ledger, draft: draft) { saved in
            guard planDrafts[draft.key] === draft else { return }
            planDrafts[draft.key] = nil
            guard planEdit === draft else { return }
            planEdit = nil
            inspector = !inspectorClosed
            if saved { planID = nil }
        }.id(ObjectIdentifier(draft))
    }

    var hasInspectorContent: Bool {
        if entering && editor != nil { return true }
        switch page {
        case .planning: return planEdit != nil || selectedPlan != nil
        case .capital:
            if addingAccount { return true }
            if capitalSelection.kind != .accounts { return capitalSelection.position != nil }
            return entryUnits.contains { $0.id == selectedUnit }
        default: return selected != nil
        }
    }

    var showsInspector: Bool { inspector && hasInspectorContent }

    private var selectedPlan: MacPlanRow? {
        report?.plans.first { $0.id == planID && $0.kind == planKind }
    }
}

extension MacLedgerWindow {
    var mood: LumenMood {
        guard !amountsHidden, let report, report.request.basis == ledger.read?.basis,
            page == .overview || page == .capital
        else { return .neutral }
        let value = page == .capital ? report.snapshot.capital.netWorth : report.difference
        guard let value else { return .neutral }
        return value.isNegative ? .deficit : .surplus
    }

    private var showRecords: MacShowRecords {
        .init { ids, scope in
            query = .init()
            query.eventIDs = Set(ids)
            recordScope = scope
            transactionsMonth = 0
            selection = []
            page = .transactions
        }
    }

    private func showAccount(_ unit: AccountUnit) {
        query = .init()
        query.account = .init(spaceID: unit.metadata.spaceID, id: unit.id)
        transactionsMonth = 0
        selection = []
        page = .transactions
    }

    func setup(_ read: FinancialEngineRead, first: Bool) -> some View {
        let store = read.basis.storeID
        let input = Binding(get: { drafts[store] }, set: { drafts[store] = $0 })
        return MacEntryForm(ledger: ledger, input: input, first: first) {
            drafts.finish(in: store)
            addingAccount = false
            inspector = !inspectorClosed
        }.id(store)
    }

    @ViewBuilder func reportPage(_ read: FinancialEngineRead) -> some View {
        if read.ledger.accounts.isEmpty {
            if !ledger.status.enabled || ledger.status.lastSync != nil {
                setup(read, first: true)
            } else {
                Button("Sync now") { Task { await ledger.sync() } }
            }
        } else if let currencies = ledger.currencies, !ledger.currencyFailed,
            let code = currencies.reportingCurrency ?? read.ledger.units.first?.currency
        {
            TimelineView(.everyMinute) { context in
                if let today = MacFinancialDateText.localDay(context.date) {
                    let month =
                        NativeStoryMonth.ifValid(year: reportMonth / 100, month: reportMonth % 100)
                        ?? NativeStoryMonth(containing: today)
                    let request = MacReport.Request(
                        basis: read.basis, month: month, today: today,
                        weekday: (locale.calendar.firstWeekday + 5) % 7 + 1, currency: code,
                        preferences: currencies, zone: .current)
                    if page == .analytics {
                        MacAnalytics(
                            ledger: ledger, request: request, read: read, selection: $analyticsSelection,
                            showRecords: showRecords)
                    } else {
                        reportBody(request, read)
                            .task(id: request) { await loadReport(request, read: read, now: context.date) }
                    }
                }
            }
        } else {
            Button("Retry") { Task { await ledger.loadCurrencies() } }
        }
    }

    private func loadReport(_ request: MacReport.Request, read: FinancialEngineRead, now: Date) async {
        reportFailed = false
        do {
            let result = try await MacReport.load(request, read: read, now: now)
            guard !Task.isCancelled && ledger.read?.basis == request.basis else { return }
            report = result
        } catch {
            if !Task.isCancelled {
                reportFailed = true
                NativeFailureLog.record("mac report", error)
            }
        }
    }

    private func reportHeader(_ request: MacReport.Request, read: FinancialEngineRead) -> some View {
        HStack {
            if page != .capital && (page != .planning || planKind == .payment || planKind == .subscription) {
                MacMonthPicker(month: request.month, key: $reportMonth, day: .constant(nil))
            } else {
                MacFinancialDateText(day: request.today)
            }
            if page == .overview || page == .planning {
                MacCalendarButton(
                    request: request, read: read, planning: page == .planning, key: $reportMonth,
                    ready: report?.request == request && !reportFailed,
                    openRecords: showRecords, openPlan: openCalendarPlan
                )
                .labelStyle(.iconOnly)
                .disabled(amountsHidden || planEdit != nil || entering)
            }
            Spacer()
            Picker(
                "Reporting currency",
                selection: Binding(
                    get: { request.currency.code },
                    set: { code in
                        if let currency = Currency(isoCode: code) { Task { await ledger.chooseCurrency(currency) } }
                    })
            ) {
                ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
            }.labelsHidden().fixedSize()
        }.padding(.horizontal).padding(.top, 12)
    }

    private func openCalendarPlan(_ source: NativePlannedItem.Source) {
        guard let row = report?.plans.first(where: { $0.matches(source) }) else { return }
        planKind = row.kind
        inspectorClosed = false
        planID = row.id
        inspector = true
    }

    private func reportBody(_ request: MacReport.Request, _ read: FinancialEngineRead) -> some View {
        VStack(spacing: 0) {
            reportHeader(request, read: read)
            if let report, report.request == request && !reportFailed {
                switch page {
                case .capital:
                    MacCapital(
                        report: report, ledger: ledger, read: read, selection: capitalSelection,
                        selectedUnit: $selectedUnit
                    ) {
                        entering = false; addingAccount = true; inspector = true
                    }
                case .planning:
                    MacPlanning(
                        report: report, ledger: ledger, kind: $planKind, selection: $planID,
                        tool: $planningTool, editing: planEdit != nil,
                        resuming: planDrafts[.init(kind: planKind, id: nil)]?.changed == true
                    ) {
                        startPlan(read, original: nil)
                    }
                default:
                    MacOverview(
                        ledger: ledger, planKind: $planKind, capitalSelection: capitalSelection,
                        report: report, empty: !read.ledger.events.contains { $0.metadata.state.hasFinancialEffect },
                        showingHistory: $showingHistory, page: $page,
                        account: { showAccount($0.unit) }, showRecords: showRecords,
                        reportMonth: $reportMonth,
                        showWeek: { week in
                            showRecords(week.days.flatMap(\.eventIDs), period: week.period)
                            query.start = week.period.start
                            query.end = week.period.end
                        })
                }
            } else if reportFailed {
                ContentUnavailableView {
                    Label("Report unavailable", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("Retry") { Task { await loadReport(request, read: read, now: Date()) } }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.sheet(item: $planningTool) { selection in
            Group {
                switch selection {
                case .life: MacLifeTools(ledger: ledger, request: request)
                case .spending: MacSpendingPlans(ledger: ledger, request: request)
                case .purchases: MacPurchaseDecisions(ledger: ledger, request: request)
                }
            }.modifier(MacSheetPrivacy()).environment(\.locale, locale)
        }
    }
}

extension MacLedgerWindow {
    func sidebar(_ book: LedgerBook) -> some View {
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
                    .accessibilityIdentifier("bookPicker")
            }
            if ledger.books.count == 1, let book = ledger.books.first {
                Text(verbatim: book.name).font(Font.allo(.subheadline)).foregroundStyle(.secondary)
            }
            Label("Overview", systemImage: "square.grid.2x2").tag(MacPage.overview)
            Label("Transactions", systemImage: "list.bullet.rectangle").tag(MacPage.transactions)
            Label("Planning", systemImage: "calendar.badge.clock").tag(MacPage.planning)
            Label("Capital", systemImage: "building.columns").tag(MacPage.capital)
            Label("Analytics", systemImage: "chart.bar.xaxis").tag(MacPage.analytics)
            Section {
                Label("Review", systemImage: "checklist").badge(ledger.waitingProposals).tag(MacPage.review)
            }
        }
        .navigationSplitViewColumnWidth(min: 160, ideal: 195, max: 260)
    }
}

extension MacLedgerWindow {
    func useCatalog(_ intent: MacWindowEntries.Intent) async -> Bool {
        guard catalog, editor == nil, ledger.canSave, !amountsHidden else { return false }
        await ledger.entries.begin(intent, in: windowID, locale: locale)
        guard catalog, editor != nil else { return false }
        catalog = false
        entering = true
        inspector = true
        return true
    }

    var draftMenu: some View {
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
        .disabled(!canEnter || ledger.entries.retained.isEmpty || editor != nil)
    }
}

extension MacLedgerWindow {
    func withPageSelection(_ view: some View) -> some View {
        view
            .onChange(of: capitalSelection.kind) { _, _ in
                selectedUnit = nil
                capitalSelection.position = nil
                capitalSelection.saved = false
                addingAccount = false
                entering = false
                inspector = false
            }
            .onChange(of: capitalSelection.position) { _, id in
                if page == .capital && id != nil && !entering { addingAccount = false; inspector = !inspectorClosed }
            }
            .onChange(of: page) { _, _ in
                visibleRecords = []
                entering = false
                inspector = !inspectorClosed
                addingAccount = false
                planEdit = nil
                planID = nil
            }
            .onChange(of: inspector) { _, shown in
                if !shown { entering = false; addingAccount = false; planEdit = nil }
            }
            .onChange(of: planKind) { _, _ in
                if selectedPlan == nil { planID = nil; planEdit = nil }
            }
            .onChange(of: planID) { _, id in
                if id != nil && !entering { planEdit = nil; inspector = !inspectorClosed }
            }
            .onChange(of: selectedUnit) { _, id in
                if page == .capital && id != nil && !entering { addingAccount = false; inspector = !inspectorClosed }
            }
            .onChange(of: selection) { _, ids in if ids.count == 1 && !entering { inspector = !inspectorClosed } }
    }
}
