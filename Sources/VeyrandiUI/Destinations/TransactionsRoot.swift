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

        private struct ResultsKey: Equatable {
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
                query: query.scoped(to: month, searching: isSearchPresented), spaceID: book.spaceID, generation: book.generation, locale: locale, hidden: hidden,
                today: today)
        }

        private var recents: [String] {
            shell.transactions.recentSearches(space: ledger.spaceID, amountsHidden: hidden)
        }

        private var query: NativeTransactionQuery { shell.transactions.query }
        private var monthDate: Date { shell.transactions.month ?? referenceDate ?? Date() }
        private var month: FinancialDateRange? { OverviewPresentation.month(containing: monthDate) }
        /// True when the month, not a filter or Search, sets the dates of the list.
        private var monthScoped: Bool { query.scoped(to: month, searching: isSearchPresented) != query }
        private var isSearchPresented: Bool { shell.transactions.isSearchPresented }
        private var selecting: Bool { shell.transactions.selecting }
        private var selected: Set<EntityID<LedgerEvent>> { shell.transactions.selected }

        var body: some View {
            @Bindable var shell = shell
            List(selection: besideRecordPane ? openRecord : nil) {
                NativeRootHeader(isSearchPresented: isSearchPresented, trailing: AnyView(monthStepper))
                Section {
                    if writable { selectionActions }
                    if hidden && isSearchPresented {
                        Text.shell("Amounts are hidden. Search does not match amounts.")
                            .font(.footnote).foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.transactions.hiddenSearch")
                    }
                    NativeTransactionsActions(
                        isSearching: isSearchPresented, openFilters: { filtersPresented = true },
                        openImport: { importPresented = true })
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
            .onChange(of: query) { _, _ in shell.transactions.selected.removeAll() }
            .onChange(of: resultsKey, initial: true) { _, key in
                guard let key, let book = ledger.book else {
                    memo = nil
                    shell.transactions.firstRecord = nil
                    return
                }
                let results = try? key.query.investigate(
                    in: book, locale: key.locale, amountsHidden: key.hidden, today: key.today)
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
                let session = NativeEntrySession(ledger: ledger)
                await session.loadDrafts()
                drafts = session
            }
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

        /// Until the new results arrive, the previous ones stay, so a keystroke does not blank the list for a frame.
        /// Results from another space or privacy mode never stay.
        private var shownResults: NativeTransactionResults? {
            guard let memo, let key = resultsKey, memo.key.spaceID == key.spaceID, memo.key.hidden == key.hidden else {
                return nil
            }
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
                        if !hidden { NativeRecordsExportSection(records: results.days.flatMap(\.records), book: book) }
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

        fileprivate var monthStepper: some View {
            NativeRootPeriodStepper(
                identifier: "native.transactions.month", canStepBack: canMoveMonth(-1),
                canStepForward: canMoveMonth(1), step: moveMonth
            ) {
                Text(monthDate, format: .dateTime.year().month(.abbreviated))
                    .accessibilityIdentifier("native.transactions.month")
            }
        }

        fileprivate func moveMonth(_ delta: Int) {
            guard canMoveMonth(delta) else { return }
            shell.transactions.month = Calendar.current.date(byAdding: .month, value: delta, to: monthDate)
        }

        /// The data bounds of DESIGN.md section 5: the earliest record or opening, and the later of today and the
        /// latest record.
        fileprivate func canMoveMonth(_ delta: Int) -> Bool {
            guard let next = Calendar.current.date(byAdding: .month, value: delta, to: monthDate),
                let period = OverviewPresentation.month(containing: next), let today
            else { return false }
            let earliest = min(
                ledger.book?.events.map(\.dates.financialDate).min() ?? today,
                ledger.book?.openings.map(\.date).min() ?? today)
            let latest = max(ledger.book?.events.map(\.dates.financialDate).max() ?? today, today)
            return period.end >= earliest && period.start <= latest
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

    private struct NativeTransactionSelectionValue: ViewModifier {
        let selecting: Bool
        let selected: Bool
        /// The record that the detail pane shows. The row is a button, so it states the list selection itself.
        let open: Bool
        @ViewBuilder func body(content: Content) -> some View {
            if selecting {
                content.accessibilityValue(Text.shell(selected ? "Selected" : "Not selected"))
            } else if open {
                content.accessibilityAddTraits(.isSelected)
            } else {
                content
            }
        }
    }
#endif
