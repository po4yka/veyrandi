#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Searches the current accepted space. Navigation retains the query and every applied filter.
    struct TransactionsRoot: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeAttachmentStore) private var attachmentStore
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        /// True beside the detail pane. The list column of a split view has a compact width class, so the panes
        /// say it.
        var besideRecordPane = false
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var filtersPresented = false
        @State private var importPresented = false
        @State private var reviewingSelection = false
        @State private var batchEditing = false
        @State private var rowTrash: LedgerEvent?
        @State private var rowEditing = false
        @State private var rowAdd: AddSheet.InitialSource?
        @State private var drafts: NativeEntrySession?
        /// The last search result and its inputs; body evaluations reuse it until an input changes.
        @State private var memo: (key: ResultsKey, results: NativeTransactionResults?)?

        private struct ResultsKey: Equatable, Sendable {
            let query: NativeTransactionQuery
            let spaceID: SpaceID
            let generation: Revision
            let locale: Locale
            let hidden: Bool
            let today: FinancialDate
        }

        private struct DraftsKey: Hashable {
            let spaceID: SpaceID
            let generation: Revision?
            let sheet: ShellSheet?
            let rowEditing: Bool
        }

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }

        private var resultsKey: ResultsKey? {
            guard let book = ledger.book, let today else { return nil }
            return ResultsKey(
                query: query.scoped(to: month, searching: isSearchPresented), spaceID: book.spaceID,
                generation: book.generation, locale: locale, hidden: hidden,
                today: today)
        }

        private var recents: [String] {
            shell.transactions.recentSearches(space: ledger.spaceID, amountsHidden: hidden)
        }

        private var query: NativeTransactionQuery { shell.transactions.query }
        private var monthDate: Date { shell.transactions.monthDate(referenceDate: referenceDate) }
        private var month: FinancialDateRange? { OverviewPresentation.month(containing: monthDate) }
        /// True when the month, not a filter or Search, sets the dates of the list.
        private var monthScoped: Bool { query.scoped(to: month, searching: isSearchPresented) != query }
        private var isSearchPresented: Bool { shell.transactions.isSearchPresented }
        private var selecting: Bool { shell.transactions.selecting }
        private var selected: Set<EntityID<LedgerEvent>> { shell.transactions.selected }

        var body: some View {
            @Bindable var shell = shell
            List(selection: besideRecordPane ? openRecord : nil) {
                NativeRootHeader(
                    isSearchPresented: isSearchPresented, trailing: AnyView(NativeTransactionsMonthStepper()))
                Section {
                    if writable, selecting { selectionActions }
                    if hidden && isSearchPresented {
                        Text.shell("Amounts are hidden. Search does not match amounts.")
                            .font(.footnote).foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.transactions.hiddenSearch")
                    }
                    // Search hides the root toolbar and its More menu, so Filters stays here while it is on.
                    if isSearchPresented { NativeTransactionsFiltersButton { filtersPresented = true } }
                    if query != NativeTransactionQuery(), let book = ledger.book {
                        NativeTransactionFilterTokens(
                            query: $shell.transactions.query, book: book, openFilters: { filtersPresented = true },
                            openCalendar: {
                                shell.open(.calendar(root: .transactions, spaceID: ledger.spaceID.rawValue))
                            })
                    }
                }
                if isSearchPresented, query.text.isEmpty, !recents.isEmpty { recentSearches }
                if let book = ledger.book {
                    results(book)
                }
            }
            .accessibilityIdentifier("native.transactions.results")
            .rootChrome(for: .transactions, search: $shell.transactions.isSearchPresented)
            // After rootChrome, so the toolbar's More menu reads the Transactions items.
            .environment(\.transactionsMenu, menu)
            .searchable(
                text: $shell.transactions.query.text, isPresented: $shell.transactions.isSearchPresented,
                placement: .navigationBarDrawer(displayMode: .automatic), prompt: Text.shell("Search"),
            )
            .searchPresentationToolbarBehavior(.avoidHidingContent)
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
            // The month and Search also change the listed records, so a selection never names a record off the list.
            .onChange(of: resultsKey?.query) { _, _ in shell.transactions.selected.removeAll() }
            .task(id: resultsKey) {
                guard let key = resultsKey, let book = ledger.book else {
                    memo = nil
                    shell.transactions.firstRecord = nil
                    return
                }
                shell.transactions.firstRecord = nil
                if !key.query.text.isEmpty {
                    try? await Task.sleep(for: .milliseconds(150))
                }
                let results = await Self.search(key, book: book)
                guard !Task.isCancelled, resultsKey == key else { return }
                memo = (key, results)
                shell.transactions.firstRecord = firstRecord(of: results, query: key.query)
            }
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

        @concurrent
        private static func search(_ key: ResultsKey, book: LedgerBook) async -> NativeTransactionResults? {
            guard !Task.isCancelled else { return nil }
            return try? key.query.investigate(in: book, locale: key.locale, amountsHidden: key.hidden, today: key.today)
        }

        /// The Transactions items of More. Export takes the shown records, so it leaves while amounts are hidden.
        private var menu: NativeTransactionsMenu {
            let records = shownResults?.days.flatMap(\.records) ?? []
            return NativeTransactionsMenu(
                selecting: selecting,
                select: { shell.transactions.selecting = true },
                filters: { filtersPresented = true },
                importStatement: { importPresented = true },
                export: hidden || records.isEmpty ? nil : ledger.book.map { (records, $0) })
        }

        /// The row of the record that the detail pane shows, and the arrow keys that move it. Select mode has its own
        /// choice of rows.
        private var openRecord: Binding<EntityID<LedgerEvent>?> {
            Binding(
                get: { selecting ? nil : shell.shownRecordID.map { .init($0) } },
                set: { id in
                    guard !selecting, let id else { return }
                    shell.openRecord(spaceID: ledger.spaceID.rawValue, eventID: id.rawValue)
                })
        }

        private func firstRecord(
            of results: NativeTransactionResults?, query: NativeTransactionQuery
        ) -> EntityID<LedgerEvent>? {
            switch query.state {
            case .planned, .draft: nil
            case .recorded, .future, nil: results?.days.first?.records.first?.id
            }
        }

        private var shownResults: NativeTransactionResults? {
            guard let memo, memo.key == resultsKey else { return nil }
            return memo.results
        }
    }

    extension TransactionsRoot {
        @ViewBuilder fileprivate func results(_ book: LedgerBook) -> some View {
            if let results = shownResults {
                switch query.state {
                case .planned:
                    if results.plans.isEmpty { noResults } else { NativeTransactionPlanRows(plans: results.plans) }
                case .draft:
                    if drafts?.retained.isEmpty != false { noResults } else { draftsBlock }
                case .recorded, .future, nil:
                    if query == NativeTransactionQuery() { draftsBlock }
                    if results.days.isEmpty {
                        noResults
                    } else {
                        NativeTransactionSummary(count: results.count, totals: results.totals)
                        ForEach(results.days) { day in
                            Section {
                                ForEach(day.records, id: \.id) { recordRow($0, book: book) }
                            } header: {
                                NativeTransactionDayHeader(day: day, today: today)
                            }
                        }
                    }
                }
            } else if let memo, memo.key == resultsKey {
                Text.shell("Choose a valid date range and current-space filters.")
            }
        }

        @ViewBuilder fileprivate var draftsBlock: some View {
            if let drafts {
                NativeEntryRetainedDrafts(entry: drafts, hidden: hidden) { draft in
                    rowAdd = .draft(draft.id)
                    rowEditing = true
                }
            }
        }

        fileprivate var recentSearches: some View {
            NativeTransactionRecentSearches(
                searches: recents,
                run: { search in
                    shell.transactions.query.text = search
                    shell.transactions.rememberSearch(search, space: ledger.spaceID, amountsHidden: hidden)
                },
                remove: { shell.transactions.removeRecentSearch($0, space: ledger.spaceID) },
                clear: { shell.transactions.clearRecentSearches(space: ledger.spaceID) })
        }

        /// One day with no other filter offers a record on that day.
        @ViewBuilder fileprivate var noResults: some View {
            if monthScoped, query.appliedFilters(amountsHidden: hidden).isEmpty, query.text.isEmpty {
                let name = monthDate.formatted(.dateTime.year().month(.abbreviated))
                ContentUnavailableView {
                    Text.shell("No records in \(name)")
                }
            } else if let day = query.day, query.appliedFilters(amountsHidden: hidden) == [.day], query.text.isEmpty {
                Text.shell("No records on this day")
                Button {
                    shell.presentAdd(on: day, from: "native.transactions.dayAdd")
                } label: {
                    Text.shell("Add a record")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.transactions.dayAdd")
                .nativeWriteControl()
            } else {
                ContentUnavailableView {
                    if verticalSizeClass == .compact && textSize.isAccessibilitySize {
                        Text.shell("No matching records")
                    } else {
                        Label {
                            Text.shell("No matching records")
                        } icon: {
                            Image(systemName: "magnifyingglass")
                        }
                    }
                }
            }
        }

        fileprivate func recordRow(_ event: LedgerEvent, book: LedgerBook) -> some View {
            Button {
                if selecting {
                    if !shell.transactions.selected.insert(event.id).inserted {
                        shell.transactions.selected.remove(event.id)
                    }
                } else {
                    shell.openRecord(spaceID: book.spaceID.rawValue, eventID: event.id.rawValue)
                }
            } label: {
                HStack {
                    if selecting {
                        Image(systemName: selected.contains(event.id) ? "checkmark.circle.fill" : "circle")
                            .accessibilityHidden(true)
                    }
                    NativeTransactionRow(event: event, showsDate: false)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .tag(event.id)
            .modifier(
                NativeTransactionSelectionValue(
                    selecting: selecting, selected: selected.contains(event.id),
                    open: besideRecordPane && shell.shownRecordID == event.id.rawValue)
            )
            .accessibilityIdentifier("native.transaction.\(event.id.rawValue.uuidString)")
            // A Viewer has no row action that changes the book.
            .swipeActions(edge: .trailing) { if writable, !selecting { trashAction(event) } }
            .swipeActions(edge: .leading) {
                if writable, !selecting {
                    if NativeRecordActions.canEdit(event) { editAction(event) }
                    selectAction(event)
                }
            }
            .contextMenu {
                if writable, !selecting {
                    if NativeRecordActions.canEdit(event) {
                        editAction(event)
                        duplicateAction(event)
                    }
                    selectAction(event)
                    trashAction(event)
                }
            }
        }

        @ViewBuilder fileprivate var selectionActions: some View {
            Button {
                shell.transactions.selecting.toggle()
                if !selecting { shell.transactions.selected.removeAll() }
            } label: {
                Text.shell(selecting ? "Done" : "Select")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.select")
            if selecting {
                // One list row, so that Select mode moves the records no further down.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        selectionEdit; selectionTrash
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        selectionEdit; selectionTrash
                    }
                }
            }
        }

        fileprivate var selectionEdit: some View {
            Button {
                batchEditing = true
            } label: {
                Text.shell("Edit")
            }
            .buttonStyle(.actionCapsule)
            .disabled(selected.isEmpty)
            .accessibilityLabel(Text.shell("Edit selected records"))
            .accessibilityIdentifier("native.transactions.editSelection")
        }

        fileprivate var selectionTrash: some View {
            Button(role: .destructive) {
                reviewingSelection = true
            } label: {
                Text.shell("Move to Trash")
            }
            .buttonStyle(.actionCapsule)
            .disabled(selected.isEmpty)
            .accessibilityLabel(Text.shell("Move selected records to Trash"))
            .accessibilityInputLabels([Text.shell("Move to Trash")])
            .accessibilityIdentifier("native.transactions.trashSelection")
        }
    }

    /// The row swipe actions and the row menu.
    extension TransactionsRoot {
        fileprivate func editAction(_ event: LedgerEvent) -> some View {
            Button {
                rowAdd = .edit(event)
                rowEditing = true
            } label: {
                Label {
                    Text.shell("Edit")
                } icon: {
                    Image(systemName: "pencil")
                }
            }
            .tint(.accentColor)
            .accessibilityIdentifier("native.transaction.row.edit")
        }

        fileprivate func duplicateAction(_ event: LedgerEvent) -> some View {
            Button {
                rowAdd = .duplicate(event)
                rowEditing = true
            } label: {
                Label {
                    Text.shell("Duplicate")
                } icon: {
                    Image(systemName: "doc.on.doc")
                }
            }
            .accessibilityIdentifier("native.transaction.row.duplicate")
        }

        fileprivate func selectAction(_ event: LedgerEvent) -> some View {
            Button {
                shell.transactions.selecting = true
                shell.transactions.selected.insert(event.id)
            } label: {
                Label {
                    Text.shell("Select")
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
            }
            .accessibilityIdentifier("native.transaction.row.select")
        }

        fileprivate func trashAction(_ event: LedgerEvent) -> some View {
            Button(role: .destructive) {
                rowTrash = event
            } label: {
                Label {
                    Text.shell("Move to Trash")
                } icon: {
                    Image(systemName: "trash")
                }
            }
            .accessibilityIdentifier("native.transaction.row.trash")
        }
    }
#endif
