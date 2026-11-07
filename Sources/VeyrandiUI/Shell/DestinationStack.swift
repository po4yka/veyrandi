#if os(iOS)
    import SwiftUI

    /// The navigation stack of one destination. It reads and writes its path in the shell state, so the stack
    /// survives a rebuild of the tab content.
    struct DestinationStack: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state

        var body: some View {
            if destination == .analytics {
                NativeAnalyticsStackScope { stack }
            } else {
                stack
            }
        }

        private var stack: some View {
            NavigationStack(path: path) {
                root
                    .navigationDestination(for: ShellRoute.self) { route in
                        ShellRouteView(route: route)
                    }
            }
            .safeAreaInset(edge: .bottom) { NativeRecordUndoBanner() }
        }

        private var path: Binding<[ShellRoute]> {
            Binding(
                get: { state.path(for: destination) },
                set: { state.setPath($0, for: destination) }
            )
        }

        @ViewBuilder private var root: some View {
            switch destination {
            case .overview: OverviewRoot()
            case .transactions: TransactionsRoot()
            case .planning: PlanningRoot().modifier(NativeReadableColumn(width: NativeReadableColumn.pageWidth))
            case .capital: CapitalRoot().modifier(NativeReadableColumn(width: NativeReadableColumn.pageWidth))
            case .analytics: AnalyticsRoot().modifier(NativeReadableColumn(width: NativeReadableColumn.pageWidth))
            }
        }
    }
#endif
