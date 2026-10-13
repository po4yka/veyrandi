#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// Searches the current accepted space. Navigation retains the query and every applied filter.
    struct TransactionsRoot: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var query = NativeTransactionQuery()
        @State private var isSearchPresented = false
        @State private var filtersPresented = false

        var body: some View {
            List {
                Section {
                    Button {
                        filtersPresented = true
                    } label: {
                        Label {
                            Text.shell("Filters")
                        } icon: {
                            Image(systemName: "line.3.horizontal.decrease")
                        }
                    }
                    .accessibilityIdentifier("native.transactions.filters")
                    Button {
                        shell.open(.trash(root: .transactions, spaceID: ledger.spaceID.rawValue))
                    } label: {
                        Text.shell("Trash")
                    }
                    .accessibilityIdentifier("native.transactions.trash")
                    if query != NativeTransactionQuery() {
                        Button {
                            query = NativeTransactionQuery()
                        } label: {
                            Text.shell("Clear search and filters")
                        }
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
                            shell.open(
                                .transactionEvent(
                                    root: .transactions, spaceID: book.spaceID.rawValue,
                                    eventID: event.id.rawValue,
                                ),
                            )
                        } label: {
                            NativeTransactionRow(event: event).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.transaction.\(event.id.rawValue.uuidString)")
                    }
                }
            } else {
                Text.shell("Choose a valid date range and current-space filters.")
            }
        }
    }
#endif
