#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct TransactionsRoot: View {
        var exportScope = NativeRecordExportScope()
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.locale) var locale
        @Environment(\.nativePalette) var palette
        @Environment(\.nativeCurrencySession) var currency
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativeBookWritable) var writable
        @Environment(\.nativeAttachmentStore) private var attachmentStore
        @Environment(NativeRecordUndoNotice.self) var undoNotice: NativeRecordUndoNotice?
        @Figures private var figures
        var besideRecordPane = false
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var filtersPresented = false
        @State var importPresented = false
        @State var reviewingSelection = false
        @State var batchEditing = false
        @State var rowTrash: LedgerEvent?
        @State var rowEditing = false
        @State var rowAdd: EntrySource?
        @State var drafts: NativeEntrySession?
        @State var memo: (key: ResultsKey, results: NativeTransactionResults?)?
        @State var firstMark: NativeFirstMark?
        @State var arrival: Revision?
        @State var dayLine: (key: NativeTransactionDayLine.Key, line: NativeTransactionDayLine?)?

        struct DraftsKey: Hashable {
            let spaceID: SpaceID
            let generation: Revision?
            let sheet: ShellSheet?
            let rowEditing: Bool
        }

        var today: FinancialDate? { ledger.financialDay(referenceDate ?? shell.now) }

        var resultsKey: ResultsKey? {
            guard let book = ledger.book, let today else { return nil }
            return ResultsKey(
                query: query.scoped(to: month, searching: isSearchPresented), spaceID: book.spaceID,
                generation: book.generation, locale: locale, hidden: hidden,
                today: today, lifeTime: figures.modelBasis)
        }

        var recents: [String] {
            shell.transactions.recentSearches(space: ledger.spaceID, amountsHidden: hidden)
        }

        var query: NativeTransactionQuery { shell.transactions.query }
        var monthDate: Date { shell.month(reference: referenceDate) }
        var month: FinancialDateRange? { OverviewPresentation.month(containing: monthDate) }
        var isSearchPresented: Bool { shell.transactions.isSearchPresented }

        private var records: some View {
            @Bindable var shell = shell
            let previous = previousDayQuery
            let tokens = previous.map { Binding.constant($0) } ?? $shell.transactions.query
            return List(selection: besideRecordPane ? openRecord : nil) {
                NativeRootHeader(
                    isSearchPresented: isSearchPresented,
                    period: AnyView(NativeTransactionsPeriodRow()))
                dayLineRow
                Group {
                    Section {
                        if writable, selecting { selectionActions }
                        if hidden && isSearchPresented {
                            Text.shell("Amounts are hidden. Search does not match amounts.")
                                .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                                .accessibilityIdentifier("native.transactions.hiddenSearch")
                        }
                        if isSearchPresented {
                            searchFilters
                        }
                        if showsTokens(tokens.wrappedValue), let book = ledger.book {
                            NativeTransactionFilterTokens(
                                query: tokens, book: book, openFilters: { filtersPresented = true },
                                openCalendar: {
                                    shell.open(.calendar(root: .transactions, spaceID: ledger.spaceID.rawValue))
                                }, today: ledger.financialDay(referenceDate)
                            )
                            .lumenPending(previous != nil, mask: false)
                        }
                    }
                    if isSearchPresented, query.text.isEmpty, !recents.isEmpty { recentSearches }
                }
                .lumenListRows(separate: besideRecordPane)
                if let book = ledger.book {
                    results(book)
                }
            }
            .accessibilityIdentifier("native.transactions.results")
            .accessibilityRotor(Text.shell("Days")) {
                ForEach((shownResults ?? pendingResults)?.days ?? []) { day in
                    AccessibilityRotorEntry(
                        Text(verbatim: NativeTransactionDayText(locale: locale).label(day.date, today: today)),
                        id: day.id)
                }
            }
            .rootChrome(for: .transactions, search: $shell.transactions.isSearchPresented)
            .environment(\.transactionsMenu, menu)
            .modifier(NativeSavedRecordScroll(shows: shows))
        }

        var body: some View {
            @Bindable var shell = shell
            Group {
                if besideRecordPane {
                    TransactionsPanesView(emptyMonthFillsWindow: emptyMonthFillsWindow) { list }
                } else {
                    list
                }
            }
            .onSubmit(of: .search) {
                shell.transactions.rememberSearch(query.text, space: ledger.spaceID, amountsHidden: hidden)
            }
            .sheet(isPresented: $filtersPresented) { NativeTransactionFilters(query: $shell.transactions.query) }
            .sheet(isPresented: $importPresented) { NativeBankImportSheet().nativeLargeFormSheet() }
            .sheet(isPresented: $reviewingSelection) {
                NativeRecordReviewSheet(action: .trash(selected.map { .init(spaceID: ledger.spaceID, id: $0) })) {
                    shell.transactions.selected.removeAll(); shell.transactions.selecting = false
                    reviewingSelection = false
                }
            }
            .sheet(isPresented: $batchEditing) {
                NativeRecordBatchEditSheet(selected: Array(selected)) {
                    shell.transactions.selected.removeAll(); shell.transactions.selecting = false
                }
            }
            .sheet(
                isPresented: Binding(get: { rowTrash != nil }, set: { if !$0 { rowTrash = nil } })
            ) {
                if let rowTrash {
                    NativeRecordReviewSheet(action: .trash([.init(spaceID: ledger.spaceID, id: rowTrash.id)])) {}
                }
            }
            .nativeAddSheet(isPresented: $rowEditing, initial: rowAdd)
            .onChange(of: resultsKey?.query) { _, _ in
                shell.transactions.selected.removeAll()
                firstMark = nil
            }
            .onAppear { arrival = ledger.book?.generation }
            .onDisappear { firstMark = nil }
            .task(id: resultsKey) {
                guard let key = resultsKey, let book = ledger.book else {
                    memo = nil
                    shell.transactions.publishFirstRecord(nil)
                    return
                }
                if let memo, memo.key == key {
                    shell.transactions.publishFirstRecord(key.query.firstRecord(in: memo.results), for: key.query)
                    return
                }
                if pendingResults == nil || memo?.key.generation != key.generation {
                    shell.transactions.publishFirstRecord(nil)
                }
                if !key.query.text.isEmpty {
                    try? await Task.sleep(for: .milliseconds(150))
                }
                let results = await key.query.search(
                    book: book, locale: key.locale, hidden: key.hidden, today: key.today,
                    lifeTime: key.lifeTime.map { .init(time: $0, refunds: ledger.lifeTimeRefunds) })
                guard !Task.isCancelled, resultsKey == key else { return }
                let saved =
                    ledger.justSaved && results?.days.isEmpty == false && memo?.key.query == key.query
                    && memo?.key.canBridge(to: key) == true
                updateFirstMark(to: results, of: book, key: key, saved: saved)
                withAnimation(saved && !reduceMotion && !showsEmptyMonth ? Motion.settle(Motion.short) : nil) {
                    memo = (key, results)
                    shell.transactions.publishFirstRecord(key.query.firstRecord(in: results), for: key.query)
                }
            }
            .task(id: dayLineKey) { await loadDayLine() }
            .onChange(of: ledger.book?.generation) { _, _ in
                let current = Set(ledger.book?.events.filter { $0.metadata.state.isActive }.map(\.id) ?? [])
                shell.transactions.selected.formIntersection(current)
            }
            .onChange(of: hidden) { _, value in
                if value, query.isAmountLookup {
                    shell.transactions.query.text = ""
                }
                if value { shell.transactions.query.remove(.amount) }
            }
            .task(
                id: DraftsKey(
                    spaceID: ledger.spaceID, generation: ledger.book?.generation, sheet: shell.sheet,
                    rowEditing: rowEditing)
            ) {
                let session = NativeEntrySession(ledger: ledger, attachments: attachmentStore)
                await session.loadDrafts()
                drafts = session
            }
        }

        private var menu: NativeTransactionsMenu {
            let records = shownResults?.days.flatMap(\.records) ?? []
            return NativeTransactionsMenu(
                selecting: selecting,
                select: { shell.transactions.selecting = true },
                filters: { filtersPresented = true },
                importStatement: { importPresented = true },
                export: hidden || records.isEmpty
                    ? nil
                    : exportScope.request.map {
                        NativeCSVDocument(
                            fileName: Localizer(locale: locale)("Records"), records: records.map(\.id), request: $0)
                    })
        }
    }

    extension TransactionsRoot {
        struct ResultsKey: Equatable, Sendable {
            let query: NativeTransactionQuery
            let spaceID: SpaceID
            let generation: Revision
            let locale: Locale
            let hidden: Bool
            let today: FinancialDate
            let lifeTime: NativeLifeTime?

            func canBridge(to next: Self) -> Bool {
                guard spaceID == next.spaceID, locale == next.locale, hidden == next.hidden,
                    today == next.today, lifeTime == next.lifeTime
                else { return false }
                if query == next.query { return true }
                return generation == next.generation && query.state == next.query.state && query.text.isEmpty
                    && next.query.text.isEmpty
            }
        }

        func showsTokens(_ shown: NativeTransactionQuery) -> Bool {
            !shown.appliedFilters(amountsHidden: hidden).isEmpty || (!isSearchPresented && !shown.text.isEmpty)
        }

        var previousDayQuery: NativeTransactionQuery? {
            guard let prior = memo?.key, prior.query.day != query.day, pendingResults != nil else { return nil }
            var previous = query
            previous.day = prior.query.day
            return previous.scoped(to: month, searching: isSearchPresented) == prior.query ? previous : nil
        }

        var pendingResults: NativeTransactionResults? {
            guard let memo, let key = resultsKey, memo.key != key,
                memo.key.canBridge(to: key)
            else { return nil }
            return memo.results
        }

        var refreshing: Bool { memo?.key.query == resultsKey?.query }

        private func shows(_ record: EntityID<LedgerEvent>) -> Bool {
            shownResults?.days.contains { $0.records.contains { $0.id == record } } == true
        }

        var shownResults: NativeTransactionResults? {
            guard let memo, memo.key == resultsKey else { return nil }
            return memo.results
        }
    }

    extension TransactionsRoot {
        private var emptyMonthFillsWindow: Bool {
            shell.emptyMonthFillsWindow(
                month, listIsEmpty: (shownResults ?? pendingResults)?.days.isEmpty, events: ledger.book?.events ?? [])
        }

        @ViewBuilder private var list: some View {
            @Bindable var shell = shell
            if isSearchPresented {
                records
                    .searchable(
                        text: $shell.transactions.query.text, isPresented: $shell.transactions.isSearchPresented,
                        placement: .navigationBarDrawer(displayMode: .automatic), prompt: Text.shell("Search")
                    )
                    .searchPresentationToolbarBehavior(.avoidHidingContent)
            } else {
                records
            }
        }

        private var openRecord: Binding<EntityID<LedgerEvent>?> {
            Binding(
                get: { selecting ? nil : shell.shownRecordID.map { .init($0) } },
                set: { id in
                    guard !selecting, let id else { return }
                    shell.openRecord(spaceID: ledger.spaceID.rawValue, eventID: id.rawValue)
                })
        }

        private var filtersButton: some View {
            NativeTransactionsFiltersButton { filtersPresented = true }
                .labelStyle(.titleAndIcon)
        }

        private var searchScope: some View {
            Text.shell("All time").font(Font.allo(.subheadline))
                .accessibilityIdentifier("native.transactions.allTime")
        }

        @ViewBuilder private var searchFilters: some View {
            if query.day == nil, query.start == nil, query.end == nil, query.state != .planned,
                query.state != .draft
            {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        filtersButton
                        searchScope
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 8) {
                        searchScope
                        filtersButton
                    }
                }
            } else {
                filtersButton
            }
        }
    }
#endif
