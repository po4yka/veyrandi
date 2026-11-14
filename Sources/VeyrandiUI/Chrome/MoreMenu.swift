#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The contextual More menu with amount privacy and Overview customization.
    struct MoreMenu: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.overviewCustomizePresentation) private var customize
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.planningMenu) private var planning
        @Environment(\.transactionsMenu) private var transactions
        @Environment(\.capitalMenu) private var capital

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

        /// The commands of the 2026-11-11 gaps: the pages of each root, and the space settings outside Personal.
        @ViewBuilder private var addedCommands: some View {
            if let space = ledger?.book?.spaceID.rawValue { rootCommands(space) }
            if !state.space.isPersonal {
                Section {
                    command("Members and space settings", symbol: "person.2", id: "shell.more.space") {
                        state.present(.settings, from: "shell.toolbar.more")
                    }
                }
            }
            if state.selection == .analytics {
                command("Categories report", symbol: "chart.pie", id: "shell.more.categories") {
                    state.open(.analytics(.categories))
                }
            }
        }

        /// The pages of each root that have no visible button there.
        @ViewBuilder private func rootCommands(_ space: UUID) -> some View {
            switch state.selection {
            case .transactions:
                if let transactions { NativeTransactionsMenuItems(menu: transactions) }
                command("Calendar", symbol: "calendar", id: "shell.more.calendar") {
                    state.open(.calendar(root: .transactions, spaceID: space))
                }
                command("Trash", symbol: "trash", id: "shell.more.trash") {
                    state.open(.trash(root: .transactions, spaceID: space))
                }
            case .planning:
                command("Month calendar", symbol: "calendar", id: "shell.more.calendar") {
                    state.open(.calendar(root: .planning, spaceID: space))
                }
                command("Plans", symbol: "list.bullet.rectangle", id: "shell.more.plans") {
                    state.open(.plans(root: .planning, spaceID: space))
                }
                command("Purchase decisions", symbol: "cart", id: "shell.more.purchases") {
                    state.open(.purchaseDecisions(root: .planning, spaceID: space))
                }
            case .capital:
                command("Accounts", symbol: "list.bullet", id: "shell.more.accounts") {
                    state.open(.accounts(root: .capital, spaceID: space))
                }
                command("Portfolio", symbol: "chart.line.uptrend.xyaxis", id: "shell.more.portfolio") {
                    state.open(.portfolio(root: .capital, spaceID: space))
                }
                if let capital { NativeCapitalMenuItems(menu: capital) }
            case .overview, .analytics:
                EmptyView()
            }
        }

        private func command(
            _ title: LocalizedStringKey, symbol: String, id: String, action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .accessibilityIdentifier(id)
        }

        var body: some View {
            Menu {
                Button {
                    state.toggleAmounts()
                } label: {
                    Label {
                        Text.shell(LocalizedStringKey(ContextCommand.amounts.titleKey(amountsHidden: amountsHidden)))
                    } icon: {
                        Image(systemName: ContextCommand.amounts.mark(amountsHidden: amountsHidden).symbolName ?? "")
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
                addedCommands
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
