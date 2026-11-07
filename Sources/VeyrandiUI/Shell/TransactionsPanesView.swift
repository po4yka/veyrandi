#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Transactions at a regular width and a text size below the accessibility sizes: the list and the Record details
    /// pane. The Transactions stack in the shell
    /// state holds the open record, so a width change turns the pane into the pushed page of the same record and back.
    struct TransactionsPanesView: View {
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            // The tab sidebar has its own control, and the list always stays beside the pane.
            NavigationSplitView(columnVisibility: .constant(.all)) {
                // The list column of a split view has a compact width class. The list keeps the regular chrome of
                // the Transactions root, such as the Close of search.
                TransactionsRoot(besideRecordPane: true)
                    .environment(\.horizontalSizeClass, .regular)
                    .navigationSplitViewColumnWidth(min: 340, ideal: 380, max: 420)
                    .toolbar(removing: .sidebarToggle)
            } detail: {
                NavigationStack(path: panePath) {
                    pane
                        .navigationDestination(for: ShellRoute.self) { ShellRouteView(route: $0) }
                }
                .environment(\.inRecordPane, true)
            }
            .navigationSplitViewStyle(.balanced)
            .safeAreaInset(edge: .bottom) { NativeRecordUndoBanner() }
            .onChange(of: ledger.book?.generation, initial: true) { _, _ in
                guard let book = ledger.book else { return }
                shell.closeOpenRecord(
                    unlessActive: Set(book.events.filter { $0.metadata.state.isActive }.map(\.id.rawValue)))
            }
        }

        private var panePath: Binding<[ShellRoute]> {
            Binding(get: { shell.recordPanePath }, set: { shell.setRecordPanePath($0) })
        }

        @ViewBuilder private var pane: some View {
            switch shell.recordPane(spaceID: ledger.spaceID.rawValue) {
            case let .record(spaceID, eventID):
                NativeTransactionDetail(spaceID: spaceID, eventID: eventID)
                    .id(eventID)
                    .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
            case .amountsHidden:
                message("Amounts are hidden", symbol: "eye.slash", identifier: "native.transactions.pane.hidden")
            case .noRecord:
                // The list beside the pane says what there is to open, so an empty pane needs no words.
                Color.clear
            }
        }

        private func message(_ key: LocalizedStringKey, symbol: String, identifier: String) -> some View {
            ContentUnavailableView {
                Label {
                    Text.shell(key)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
