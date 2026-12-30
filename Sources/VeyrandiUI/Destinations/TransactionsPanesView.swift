#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct TransactionsPanesView<RecordList: View>: View {
        let emptyMonthFillsWindow: Bool
        @ViewBuilder let list: RecordList
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(RouteDestination.self) private var routes
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var bannerHeight: CGFloat = 0

        var body: some View {
            ZStack {
                panes
                    .opacity(emptyMonthFillsWindow ? 0 : 1)
                    .allowsHitTesting(!emptyMonthFillsWindow)
                    .accessibilityHidden(emptyMonthFillsWindow)
                if emptyMonthFillsWindow {
                    NavigationStack { list }
                }
            }
            .lumenPage()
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
                shell.closeOpenRecord { book.event(id: .init($0))?.metadata.state.isActive == true }
            }
        }

        private var panes: some View {
            NavigationSplitView(columnVisibility: .constant(.all)) {
                ZStack {
                    if emptyMonthFillsWindow {
                        Color.clear
                            .navigationTitle(Text(verbatim: " "))
                            .toolbarTitleDisplayMode(.large)
                    } else {
                        list.environment(\.nativeRootActionsInPane, shell.recordPanePath.isEmpty)
                    }
                }
                .environment(\.horizontalSizeClass, .regular)
                .navigationSplitViewColumnWidth(min: 340, ideal: 380, max: 420)
                .toolbar(removing: .sidebarToggle)
            } detail: {
                NavigationStack(path: panePath) {
                    pane
                        .lumenPage()
                        .toolbar {
                            RootPaneActions(
                                destination: .transactions,
                                isSearchPresented: Binding(
                                    get: { shell.transactions.isSearchPresented },
                                    set: { shell.transactions.isSearchPresented = $0 }))
                        }
                        .navigationDestination(for: ShellRoute.self) { routes.render($0) }
                }
                .environment(\.inRecordPane, true)
            }
            .navigationSplitViewStyle(.balanced)
        }

        private var panePath: Binding<[ShellRoute]> {
            Binding(get: { shell.recordPanePath }, set: { shell.setRecordPanePath($0) })
        }

        @ViewBuilder private var pane: some View {
            switch shell.recordPane(spaceID: ledger.spaceID.rawValue) {
            case let .record(spaceID, eventID):
                let month = shell.month(reference: referenceDate)
                let waiting =
                    shell.openRecordID == nil
                    && shell.transactions.waitsForFirstRecord(in: OverviewPresentation.month(containing: month))
                NativeTransactionDetail(spaceID: spaceID, eventID: eventID)
                    .id(eventID)
                    .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
                    .transformEnvironment(\.nativeBookWritable) { if waiting { $0 = false } }
                    .lumenPending(waiting)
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
