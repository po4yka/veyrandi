#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewEmptyOwner: View {
        let kind: DashboardBlockKind
        @Environment(ShellState.self) var shell
        var body: some View {
            LumenList {
                Text.shell("Add source data to see this block.")
                Button {
                    shell.selection = destination
                } label: {
                    Text.shell("Open section")
                }.buttonStyle(.actionCapsule)
            }
            .navigationTitle(Text.shell(LocalizedStringKey(kind.overviewKey)))
        }

        private var destination: RootDestination {
            [.capital, .assets, .liabilities, .debt, .netWorth].contains(kind) ? .capital : .planning
        }
    }
#endif
