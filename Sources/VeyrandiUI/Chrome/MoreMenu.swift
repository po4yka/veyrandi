#if os(iOS)
    import SwiftUI

    /// The More menu. Its first and only item is Hide amounts or Show amounts.
    struct MoreMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.overviewCustomizeAction) private var customize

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
                if state.selection == .overview, let customize {
                    Button(action: customize) {
                        Label {
                            Text.shell("Customize Overview")
                        } icon: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                    .accessibilityIdentifier("native.overview.customize")
                }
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
