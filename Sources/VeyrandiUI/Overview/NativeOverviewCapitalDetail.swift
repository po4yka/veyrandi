#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewPositions: View {
        let snapshot: NativeOverviewSnapshot
        let liabilities: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            List {
                Group {
                    if let date = NativeFinancialDay.display(snapshot.capital.asOf) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                    let positions = liabilities ? snapshot.capital.liabilities : snapshot.capital.assets
                    if positions.isEmpty {
                        Text.shell("Add source data to see this block.")
                        NativeOverviewCreationAction(destination: .capital, key: "Open section")
                    }
                    ForEach(positions, id: \.id) { position in
                        if let route = route(position) {
                            NavigationLink(value: route) { positionRow(position) }
                        } else {
                            positionRow(position)
                        }
                    }
                    if !snapshot.capital.gaps.isEmpty {
                        Text.shell("Some values are unavailable. Open the source to check its basis.")
                    }
                }
                .lumenListRows()
            }
            .lumenPage()
            .navigationTitle(Text.shell(liabilities ? "Liabilities" : "Assets")).toolbarTitleDisplayMode(.inline)
        }

        private func positionRow(_ position: NativeOverviewPosition) -> some View {
            NativePositionRow(
                name: hidden ? Localizer(locale: locale)("Account") : position.name,
                amount: position.amount, isEstimated: position.isEstimated, showsShare: !liabilities,
                percent: position.compactPercent)
        }

        private func route(_ position: NativeOverviewPosition) -> ShellRoute? {
            let space = ledger.spaceID.rawValue
            if let unitID = position.accountUnitID {
                return .accountUnit(root: .overview, spaceID: space, unitID: unitID.rawValue)
            }
            if let debtID = position.debtID { return .debt(root: .overview, spaceID: space, debtID: debtID.rawValue) }
            if let holdingID = position.holdingID {
                return .investment(root: .overview, spaceID: space, positionID: holdingID.rawValue)
            }
            if let noncashID = position.noncashID {
                return .noncash(root: .overview, spaceID: space, positionID: noncashID.rawValue)
            }
            return nil
        }
    }

    /// The Net worth detail: the figures of today with the balance bar, the change rows of the selected month, the
    /// history chart with its readout and range control, and the Snapshots list. A chart mark and a list row
    /// select the same snapshot and open the same detail, a route that names the day and that the page resolves
    /// from the published result; Show as list moves to the Snapshots list.
    struct NativeOverviewCapitalHistory: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var selection: FinancialDate?
        @AccessibilityFocusState private var snapshotsFocused: Bool

        private static let snapshotsID = "native.chart.netWorthHistory.snapshots"

        private var history: NativeNetWorthHistory {
            .init(points: snapshot.capital.monthly, today: snapshot.query.today)
        }

        var body: some View {
            ScrollViewReader { proxy in
                List {
                    Group {
                        totals
                        changes
                        Section {
                            NativeNetWorthHistoryChart(
                                history: history, currency: snapshot.query.reportingCurrency, selection: $selection,
                                showList: { showList(proxy) }, showSnapshot: showSnapshot)
                        }
                    }
                    .lumenListRows()
                    // This section states the place of each row, so its identifier stays the target of the scroll.
                    NativeNetWorthSnapshotsSection(
                        history: history, selection: $selection, open: showSnapshot, focus: $snapshotsFocused
                    )
                    .id(Self.snapshotsID)
                }
            }
            .lumenPage()
            .navigationTitle(Text.shell("Net worth")).toolbarTitleDisplayMode(.inline)
        }

        private var totals: some View {
            let capital = snapshot.capital
            return Section {
                figure("Assets", capital.assetTotal)
                figure("Liabilities", capital.liabilityTotal)
                figure("Net worth", capital.netWorth).accessibilityIdentifier("native.chart.balanceBar")
                NativeCapitalBalanceBar(
                    shares: NativeCapitalBalanceShares(
                        assets: capital.assetTotal, liabilities: capital.liabilityTotal, netWorth: capital.netWorth),
                    isIncomplete: capital.assetTotal == nil || capital.liabilityTotal == nil || capital.netWorth == nil
                )
                .padding(.vertical, 4)
            } header: {
                if let date = NativeFinancialDay.display(capital.asOf) {
                    Text(date, format: .dateTime.day().month().year()).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }

        private func figure(_ key: LocalizedStringKey, _ money: Money?) -> some View {
            LabeledContent {
                OverviewAmount(money: money, estimated: snapshot.capital.isEstimated)
            } label: {
                Text.shell(key)
            }
        }

        private var changes: some View {
            Section {
                LabeledContent {
                    OverviewAmount(
                        money: snapshot.capital.monthChange, signed: true, estimated: snapshot.capital.isEstimated)
                } label: {
                    Text.shell("Change in the selected month")
                }
                LabeledContent {
                    OverviewAmount(
                        money: snapshot.capital.cashFlow, signed: true, estimated: snapshot.capital.isEstimated)
                } label: {
                    Text.shell("Cash flow")
                }
                LabeledContent {
                    OverviewAmount(
                        money: snapshot.capital.valuationChange, signed: true, estimated: snapshot.capital.isEstimated)
                } label: {
                    Text.shell("Valuation change")
                }
            }
        }

        /// Pushes the detail of the snapshot of `day`.
        private func showSnapshot(_ day: FinancialDate) {
            shell.open(ledger.spaceID.overviewRoute(.capitalSnapshot(day)))
        }

        /// The Snapshots list is the list equivalent of the chart, so this moves the view and the VoiceOver focus
        /// to it. Reduce Motion scrolls at once.
        private func showList(_ proxy: ScrollViewProxy) {
            withAnimation(reduceMotion ? nil : Motion.settle()) {
                proxy.scrollTo(Self.snapshotsID, anchor: .top)
            }
            snapshotsFocused = true
        }
    }

    struct NativeOverviewOptionalSection: View {
        let kind: DashboardBlockKind
        let snapshot: NativeOverviewSnapshot
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var creating = false
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                OverviewSectionTitle(key: kind.overviewKey, showsChevron: false)
                content
            }
            .sheet(isPresented: $creating) { creationEditor }
        }

        private func creationButton(_ key: String) -> some View {
            Button {
                creating = true
            } label: {
                Text.shell(LocalizedStringKey(key))
            }
            .buttonStyle(.actionCapsule)
            .disabled(ledger.financialRead == nil)
            .accessibilityIdentifier("native.overview.new." + kind.overviewID)
        }

        @ViewBuilder private var creationEditor: some View {
            let day = snapshot.query.today
            switch kind {
            case .budget:
                if let end = try? day.adding(days: 365) {
                    NativeBudgetForm(
                        input: .init(spaceID: ledger.spaceID, anchor: day, horizonEnd: end),
                        locale: locale, draft: nil)
                }
            case .subscriptions:
                NativeSubscriptionForm(original: nil, spaceID: ledger.spaceID, day: day, locale: locale)
            case .debt:
                NativeDebtForm(input: .init(spaceID: ledger.spaceID, opened: day), locale: locale)
            default: Text.shell("Unavailable")
            }
        }

        @ViewBuilder private var content: some View {
            switch kind {
            case .capital:
                NavigationLink(value: ledger.spaceID.overviewRoute(.capitalHistory)) {
                    OverviewAmount(
                        money: snapshot.capital.netWorth, prominent: true, estimated: snapshot.capital.isEstimated)
                }
            case .budget:
                NativeOverviewBudgetRows(budgets: snapshot.budgets, today: snapshot.query.today)
                if snapshot.budgets.isEmpty {
                    creationButton("New budget")
                }
            case .subscriptions:
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(ledger.book?.planning.subscriptions ?? [], id: \.subscription.id) { plan in
                        NavigationLink(
                            value: ShellRoute.subscription(
                                root: .overview, spaceID: ledger.spaceID.rawValue,
                                ownerID: plan.subscription.id.rawValue)
                        ) {
                            Text(
                                verbatim: hidden ? Localizer(locale: locale)("Subscription") : plan.subscription.name
                            )
                        }
                    }
                    if ledger.book?.planning.subscriptions.isEmpty == false {
                        NativeSubscriptionCostsLink(root: .overview)
                    }
                }
                creationButton("New subscription")
            case .debt:
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                        NavigationLink(
                            value: ShellRoute.debt(
                                root: .overview, spaceID: ledger.spaceID.rawValue, debtID: plan.debt.id.rawValue)
                        ) {
                            Text(verbatim: hidden ? Localizer(locale: locale)("Debt") : plan.debt.definition.name)
                        }
                    }
                }
                creationButton("New debt")
            case .plans:
                NativeOverviewCreationAction(destination: .planning, key: "Open Planning")
            default: NativeOverviewCreationAction(destination: .planning, key: "Open Planning")
            }
        }
    }

    struct NativeOverviewCreationAction: View {
        let destination: RootDestination
        let key: String
        @Environment(ShellState.self) private var shell
        var body: some View {
            Button {
                shell.selection = destination
            } label: {
                Text.shell(LocalizedStringKey(key))
            }
            .buttonStyle(.actionCapsule)
        }
    }
#endif
