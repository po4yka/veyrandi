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
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var filtersPresented = false
        @State private var reviewingSelection = false
        @State private var batchEditing = false
        @State private var rowTrash: LedgerEvent?
        @State private var rowEditing = false
        @State private var rowAdd: AddSheet.InitialSource?
        /// The last search result and its inputs; body evaluations reuse it until an input changes.
        @State private var memo: (key: ResultsKey, records: [LedgerEvent]?)?

        private struct ResultsKey: Equatable {
            let query: NativeTransactionQuery
            let spaceID: SpaceID
            let generation: Revision
            let locale: Locale
            let hidden: Bool
        }

        private var resultsKey: ResultsKey? {
            ledger.book.map {
                ResultsKey(query: query, spaceID: $0.spaceID, generation: $0.generation, locale: locale, hidden: hidden)
            }
        }

        private var query: NativeTransactionQuery { shell.transactions.query }
        private var isSearchPresented: Bool { shell.transactions.isSearchPresented }
        private var selecting: Bool { shell.transactions.selecting }
        private var selected: Set<EntityID<LedgerEvent>> { shell.transactions.selected }

        var body: some View {
            @Bindable var shell = shell
            List {
                NativeRootHeader(isSearchPresented: isSearchPresented)
                Section {
                    selectionActions
                    if hidden && isSearchPresented {
                        Text.shell("Amounts are hidden. Search does not match amounts.")
                            .font(.footnote).foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.transactions.hiddenSearch")
                    }
                    filterAndTrashActions
                    if query != NativeTransactionQuery() {
                        Button {
                            shell.transactions.query = NativeTransactionQuery()
                        } label: {
                            Text.shell("Clear search and filters")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                }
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
            .sheet(isPresented: $filtersPresented) { NativeTransactionFilters(query: $shell.transactions.query) }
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
                guard let key, let book = ledger.book else { memo = nil; return }
                memo = (key, try? key.query.results(in: book, locale: key.locale, amountsHidden: key.hidden))
            }
            .onChange(of: ledger.book?.generation) { _, _ in
                let current = Set(ledger.book?.events.filter { $0.metadata.state.isActive }.map(\.id) ?? [])
                shell.transactions.selected.formIntersection(current)
            }
            .onChange(of: hidden) { _, value in
                if value, query.isAmountLookup {
                    shell.transactions.query.text = ""
                }
            }
        }

        @ViewBuilder private var filterAndTrashActions: some View {
            if verticalSizeClass == .compact {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        filtersButton(inline: true).fixedSize(horizontal: true, vertical: false)
                        trashButton(inline: true).fixedSize(horizontal: true, vertical: false)
                        calendarButton(inline: true).fixedSize(horizontal: true, vertical: false)
                        NativeTransactionsImportButton(inline: true).fixedSize(horizontal: true, vertical: false)
                    }
                    .labelStyle(.titleAndIcon)
                    .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 12) {
                        filtersButton()
                        trashButton()
                        calendarButton()
                        NativeTransactionsImportButton()
                    }
                }
            } else {
                filtersButton()
                trashButton()
                calendarButton()
                NativeTransactionsImportButton()
            }
        }

        private func filtersButton(inline: Bool = false) -> some View {
            Button {
                filtersPresented = true
            } label: {
                Label {
                    Text.shell("Filters")
                        .fixedSize(horizontal: inline, vertical: false)
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.filters")
        }

        /// Until the new results arrive, the previous ones stay, so a keystroke does not blank the list for a frame.
        /// Results from another space or privacy mode never stay.
        private var shownRecords: [LedgerEvent]? {
            guard let memo, let key = resultsKey, memo.key.spaceID == key.spaceID, memo.key.hidden == key.hidden else {
                return nil
            }
            return memo.records
        }

        @ViewBuilder private func results(_ book: LedgerBook) -> some View {
            if let records = shownRecords {
                if records.isEmpty {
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
                } else {
                    ForEach(records, id: \.id) { event in
                        Button {
                            if selecting {
                                if !shell.transactions.selected.insert(event.id).inserted {
                                    shell.transactions.selected.remove(event.id)
                                }
                            } else {
                                shell.open(
                                    .transactionEvent(
                                        root: .transactions, spaceID: book.spaceID.rawValue, eventID: event.id.rawValue)
                                )
                            }
                        } label: {
                            HStack {
                                if selecting {
                                    Image(systemName: selected.contains(event.id) ? "checkmark.circle.fill" : "circle")
                                        .accessibilityHidden(true)
                                }
                                NativeTransactionRow(event: event)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .modifier(
                            NativeTransactionSelectionValue(
                                selecting: selecting, selected: selected.contains(event.id))
                        )
                        .accessibilityIdentifier("native.transaction.\(event.id.rawValue.uuidString)")
                        .swipeActions(edge: .trailing) { if !selecting { trashAction(event) } }
                        .swipeActions(edge: .leading) {
                            if !selecting {
                                if NativeRecordActions.canEdit(event) { editAction(event) }
                                selectAction(event)
                            }
                        }
                        .contextMenu {
                            if !selecting {
                                if NativeRecordActions.canEdit(event) {
                                    editAction(event)
                                    duplicateAction(event)
                                }
                                selectAction(event)
                                trashAction(event)
                            }
                        }
                    }
                }
            } else if let memo, memo.key == resultsKey {
                Text.shell("Choose a valid date range and current-space filters.")
            }
        }

        @ViewBuilder private var selectionActions: some View {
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

        private var selectionEdit: some View {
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

        private var selectionTrash: some View {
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

    extension TransactionsRoot {
        fileprivate func calendarButton(inline: Bool = false) -> some View {
            Button {
                shell.open(.calendar(root: .transactions, spaceID: ledger.spaceID.rawValue))
            } label: {
                Label {
                    Text.shell("Calendar").fixedSize(horizontal: inline, vertical: false)
                } icon: {
                    Image(systemName: "calendar")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.calendar")
        }

        fileprivate func trashButton(inline: Bool = false) -> some View {
            Button {
                shell.open(.trash(root: .transactions, spaceID: ledger.spaceID.rawValue))
            } label: {
                Text.shell("Trash")
                    .fixedSize(horizontal: inline, vertical: false)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.trash")
        }
    }

    /// Opens the bank-file import of the current space (F-023).
    private struct NativeTransactionsImportButton: View {
        var inline = false
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var importing = false

        var body: some View {
            Button {
                importing = true
            } label: {
                Text.shell("Import statement")
                    .fixedSize(horizontal: inline, vertical: false)
            }
            .buttonStyle(.actionCapsule)
            .disabled(ledger.book == nil)
            .accessibilityIdentifier("native.transactions.import")
            .sheet(isPresented: $importing) { NativeBankImportSheet() }
        }
    }

    private struct NativeTransactionSelectionValue: ViewModifier {
        let selecting: Bool
        let selected: Bool
        @ViewBuilder func body(content: Content) -> some View {
            if selecting {
                content.accessibilityValue(Text.shell(selected ? "Selected" : "Not selected"))
            } else {
                content
            }
        }
    }
#endif
