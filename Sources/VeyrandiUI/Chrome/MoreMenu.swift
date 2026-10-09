#if os(iOS)
    import SwiftUI

    /// The More menu. Its first and only item is Hide amounts or Show amounts.
    struct MoreMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            Menu {
                Button {
                    state.toggleAmounts()
                } label: {
                    Label {
                        Text.shell(LocalizedStringKey(ContextCommand.amounts.titleKey(amountsHidden: amountsHidden)))
                    } icon: {
                        Image(systemName: ContextCommand.amounts.symbolName(amountsHidden: amountsHidden))
                    }
                }
                .accessibilityIdentifier("shell.more.amounts")
            } label: {
                Label {
                    Text.shell("More")
                } icon: {
                    Image(systemName: "ellipsis")
                }
            }
            .accessibilityIdentifier("shell.toolbar.more")
        }
    }
#endif
