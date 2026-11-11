#if os(iOS)
    import SwiftUI

    /// The contextual More menu with amount privacy and Overview customization.
    struct MoreMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.overviewCustomizePresentation) private var customize
        @Environment(\.planningMenu) private var planning

        private var placesReport: some View {
            Button {
                state.open(.analytics(.places))
            } label: {
                Label {
                    Text.shell("Places report")
                } icon: {
                    Image(systemName: "map")
                }
            }
            .accessibilityIdentifier("native.analytics.placesReport")
        }

        var body: some View {
            Menu {
                Button {
                    state.toggleAmounts()
                } label: {
                    Label {
                        Text.shell(LocalizedStringKey(ContextCommand.amounts.titleKey(amountsHidden: amountsHidden)))
                    } icon: {
                        Image(systemName: ContextCommand.amounts.symbolName(amountsHidden: amountsHidden))
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .accessibilityIdentifier("shell.more.amounts")
                if state.selection == .overview, let customize {
                    Button {
                        customize.wrappedValue = true
                    } label: {
                        Label {
                            Text.shell("Customize Overview")
                        } icon: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                    .accessibilityIdentifier("native.overview.customize")
                }
                if state.selection == .planning, let planning { NativePlanningMenuItems(menu: planning) }
                if state.selection == .analytics {
                    Button {
                        state.open(.analytics(.weekOverWeek))
                    } label: {
                        Label {
                            Text.shell("Compare periods")
                        } icon: {
                            Image(systemName: "arrow.left.arrow.right")
                        }
                    }
                    .accessibilityIdentifier("native.analytics.comparePeriods")
                    placesReport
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
