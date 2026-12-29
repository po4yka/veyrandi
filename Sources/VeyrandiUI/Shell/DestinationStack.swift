#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct DestinationStack: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.horizontalSizeClass) private var widthClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Namespace private var tripZoom
        @State private var bannerHeight: CGFloat = 0

        var body: some View {
            if destination != .overview, !isOpen {
                Color.clear.lumenPage()
            } else if destination == .analytics {
                NativeAnalyticsStackScope { stack }
            } else if destination == .transactions, showsRecordPanes {
                TransactionsRoot(besideRecordPane: true)
            } else {
                stack
            }
        }

        private var isOpen: Bool { ledger?.book != nil }

        private var showsRecordPanes: Bool { TransactionsRecordPane.shown(widthClass: widthClass, textSize: textSize) }

        private var stack: some View {
            NavigationStack(path: path) {
                root
                    .navigationDestination(for: ShellRoute.self) { route in
                        ShellRouteView(route: route)
                    }
            }
            .environment(\.nativeTripZoom, tripZoom)
            .environment(\.nativeRecordUndoBannerHeight, bannerHeight)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) { NativeRecordUndoBanner() }
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        bannerHeight = $0
                    }
            }
        }

        private var path: Binding<[ShellRoute]> {
            Binding(
                get: { isOpen ? state.path(for: destination) : [] },
                set: { if isOpen { state.setPath($0, for: destination) } }
            )
        }

        @ViewBuilder private var root: some View {
            switch destination {
            case .overview: OverviewRoot()
            case .transactions: TransactionsRoot()
            case .planning:
                PlanningRoot().modifier(NativeReadableColumn(width: NativeReadableColumn.pageWidth, columns: true))
            case .capital:
                CapitalRoot().modifier(NativeReadableColumn(width: NativeReadableColumn.pageWidth, columns: true))
            case .analytics: AnalyticsRoot().modifier(NativeReadableColumn(width: .infinity, columns: true))
            }
        }
    }
#endif
