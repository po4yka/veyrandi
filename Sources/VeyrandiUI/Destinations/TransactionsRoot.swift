#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// Searches the current accepted space. Navigation retains the query and every applied filter.
    struct TransactionsRoot: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeRootHeader) private var rootHeader
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var query = NativeTransactionQuery()
        @State private var isSearchPresented = false
        @State private var filtersPresented = false
        @State private var selecting = false
        @State private var selected: Set<EntityID<LedgerEvent>> = []
        @State private var reviewingSelection = false

        var body: some View {
            List {
                if let rootHeader { rootHeader }
                Section {
                    selectionActions
                    if hidden && isSearchPresented {
                        Text.shell("Amounts are hidden. Search does not match amounts.")
                            .font(.footnote).foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.transactions.hiddenSearch")
                    }
                    Button {
                        filtersPresented = true
                    } label: {
                        Label {
                            Text.shell("Filters")
                        } icon: {
                            Image(systemName: "line.3.horizontal.decrease")
                        }
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.transactions.filters")
                    Button {
                        shell.open(.trash(root: .transactions, spaceID: ledger.spaceID.rawValue))
                    } label: {
                        Text.shell("Trash")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.transactions.trash")
                    if query != NativeTransactionQuery() {
                        Button {
                            query = NativeTransactionQuery()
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
            .rootChrome(for: .transactions, search: $isSearchPresented)
            .searchable(
                text: $query.text, isPresented: $isSearchPresented,
                placement: .navigationBarDrawer(displayMode: .automatic), prompt: Text.shell("Search"),
            )
            .searchPresentationToolbarBehavior(.avoidHidingContent)
            .sheet(isPresented: $filtersPresented) { NativeTransactionFilters(query: $query) }
            .sheet(isPresented: $reviewingSelection) {
                NativeRecordReviewSheet(action: .trash(selected.map { .init(spaceID: ledger.spaceID, id: $0) })) {
                    selected.removeAll(); selecting = false; reviewingSelection = false
                }
            }
            .onChange(of: query) { _, _ in selected.removeAll() }
            .onChange(of: ledger.book?.generation) { _, _ in
                let current = Set(ledger.book?.events.filter { $0.metadata.state.isActive }.map(\.id) ?? [])
                selected.formIntersection(current)
            }
            .onChange(of: hidden) { _, value in
                if value, query.isAmountLookup {
                    query.text = ""
                }
            }
        }

        @ViewBuilder private func results(_ book: LedgerBook) -> some View {
            if let records = try? query.results(in: book, locale: locale, amountsHidden: hidden) {
                if records.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text.shell("No matching records")
                        } icon: {
                            Image(systemName: "magnifyingglass")
                        }
                    }
                } else {
                    ForEach(records, id: \.id) { event in
                        Button {
                            if selecting {
                                if !selected.insert(event.id).inserted { selected.remove(event.id) }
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
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .modifier(
                            NativeTransactionSelectionValue(
                                selecting: selecting, selected: selected.contains(event.id))
                        )
                        .accessibilityIdentifier("native.transaction.\(event.id.rawValue.uuidString)")
                    }
                }
            } else {
                Text.shell("Choose a valid date range and current-space filters.")
            }
        }

        @ViewBuilder private var selectionActions: some View {
            Button {
                selecting.toggle()
                if !selecting { selected.removeAll() }
            } label: {
                Text.shell(selecting ? "Done" : "Select")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.select")
            if selecting {
                Button(role: .destructive) {
                    reviewingSelection = true
                } label: {
                    Text.shell("Move selected records to Trash")
                }
                .buttonStyle(.actionCapsule)
                .disabled(selected.isEmpty)
                .accessibilityIdentifier("native.transactions.trashSelection")
            }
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
