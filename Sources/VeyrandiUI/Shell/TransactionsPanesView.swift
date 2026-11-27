#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct TransactionsPanesView: View {
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var bannerHeight: CGFloat = 0

        var body: some View {
            NavigationSplitView(columnVisibility: .constant(.all)) {
                TransactionsRoot(besideRecordPane: true)
                    .environment(\.horizontalSizeClass, .regular)
                    .navigationSplitViewColumnWidth(min: 340, ideal: 380, max: 420)
                    .toolbar(removing: .sidebarToggle)
            } detail: {
                NavigationStack(path: panePath) {
                    pane
                        .lumenPage()
                        .navigationDestination(for: ShellRoute.self) { ShellRouteView(route: $0) }
                }
                .environment(\.inRecordPane, true)
            }
            .navigationSplitViewStyle(.balanced)
            .lumenSplitPage()
            .environment(\.nativeRecordUndoBannerHeight, bannerHeight)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) { NativeRecordUndoBanner() }
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        bannerHeight = $0
                    }
            }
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
