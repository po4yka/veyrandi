#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeOverviewCapital.ComparisonGap {
        var message: LocalizedStringKey {
            switch self {
            case .future: "This period has not started."
            case .noEarlierSnapshot: "No earlier snapshot"
            case .incomplete: "Some values are unavailable. Open the source to check its basis."
            }
        }
    }

    struct NativeOverviewPositions: View {
        let snapshot: NativeOverviewSnapshot
        let liabilities: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        private var positions: [NativeOverviewPosition] {
            let capital = snapshot.capital
            if hidden { return (capital.assets + capital.liabilities).sorted { $0.id < $1.id } }
            return liabilities ? capital.liabilities : capital.assets
        }

        var body: some View {
            LumenList {
                if let date = NativeFinancialDay.display(snapshot.capital.asOf) {
                    Text(date, format: .dateTime.day().month().year())
                }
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
                if positions.contains(where: { $0.amount == nil }) {
                    Text.shell("Some values are unavailable. Open the source to check its basis.")
                }
            }
            .navigationTitle(Text.shell(hidden ? "Net worth" : liabilities ? "Liabilities" : "Assets"))
            .toolbarTitleDisplayMode(.inline)
        }

        private func positionRow(_ position: NativeOverviewPosition) -> some View {
            NativePositionRow(
                name: NativeNameMask.name(position.name, hidden: hidden),
                amount: position.amount, isEstimated: position.isEstimated, showsShare: !hidden && !liabilities,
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
                        if !history.rows.isEmpty {
                            Section {
                                NativeNetWorthHistoryChart(
                                    history: history, currency: snapshot.query.reportingCurrency, selection: $selection,
                                    showList: { showList(proxy) }, showSnapshot: showSnapshot)
                            }
                        }
                    }
                    .lumenListRows()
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
            let partial = capital.partial
            return Section {
                figure(
                    "Assets", capital.assetTotal ?? partial?.assets,
                    estimated: capital.assetTotal == nil ? partial?.estimates.assets == true : capital.estimates.assets,
                    incomplete: capital.assetTotal == nil && partial != nil)
                figure(
                    "Liabilities", capital.liabilityTotal ?? partial?.liabilities,
                    estimated: capital.liabilityTotal == nil
                        ? partial?.estimates.liabilities == true : capital.estimates.liabilities,
                    incomplete: capital.liabilityTotal == nil && partial != nil)
                figure(
                    "Net worth", capital.netWorth ?? partial?.netWorth,
                    estimated: capital.netWorth == nil
                        ? partial?.estimates.netWorth == true : capital.estimates.netWorth,
                    incomplete: capital.netWorth == nil && partial != nil
                )
                .accessibilityIdentifier("native.chart.balanceBar")
                if capital.netWorth == nil && !capital.missing.isEmpty {
                    NativeCapitalMissingValues(capital: capital, root: .overview).padding(.vertical, 4)
                }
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

        private func figure(
            _ key: LocalizedStringKey, _ money: Money?, estimated: Bool, signed: Bool = false, incomplete: Bool = false
        ) -> some View {
            LabeledContent {
                VStack(alignment: .trailing, spacing: 4) {
                    OverviewAmount(money: money, signed: signed, estimated: estimated)
                    if incomplete {
                        Text.shell("Known amounts only").font(Font.allo(.footnote)).foregroundStyle(
                            OverviewColors.secondaryLabel)
                    }
                }
            } label: {
                Text.shell(key)
            }
        }

        private var changes: some View {
            let capital = snapshot.capital
            return Section {
                if let gap = capital.comparisonGap {
                    Text.shell(gap.message).foregroundStyle(OverviewColors.secondaryLabel)
                } else {
                    figure(
                        "Change in the selected month", capital.monthChange, estimated: capital.changeEstimated,
                        signed: true)
                }
                if capital.comparisonGap != .future {
                    figure("Difference", capital.cashFlow, estimated: capital.cashFlowEstimated, signed: true)
                    if capital.monthChange != nil {
                        figure(
                            "Valuation change", capital.valuationChange, estimated: capital.valuationEstimated,
                            signed: true)
                    }
                }
            }
        }

        private func showSnapshot(_ day: FinancialDate) {
            shell.open(ledger.spaceID.overviewRoute(.capitalSnapshot(day)))
        }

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

        private func newBudget(_ day: FinancialDate) -> NativeBudgetInput? {
            do {
                return try NativeBudgetInput(spaceID: ledger.spaceID, monthOf: day)
            } catch {
                NativeFailureLog.record("overview new budget", error)
                return nil
            }
        }

        @ViewBuilder private var creationEditor: some View {
            let day = snapshot.query.today
            switch kind {
            case .budget:
                if let input = newBudget(day) {
                    NativeBudgetForm(input: input, locale: locale, draft: nil)
                }
            case .subscriptions:
                NativeSubscriptionForm(original: nil, spaceID: ledger.spaceID, day: day, locale: locale)
            case .debt:
                NativeDebtForm(
                    input: .init(
                        spaceID: ledger.spaceID, opened: day, currency: snapshot.query.reportingCurrency),
                    locale: locale, now: ledger.now())
            default: Text.shell("Unavailable")
            }
        }

        @ViewBuilder private var content: some View {
            switch kind {
            case .capital:
                NavigationLink(value: ledger.spaceID.overviewRoute(.capitalHistory)) {
                    OverviewAmount(
                        money: snapshot.capital.netWorth, prominent: true,
                        estimated: snapshot.capital.estimates.netWorth)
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
                                verbatim: NativeNameMask.name(plan.subscription.name, hidden: hidden)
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
                            Text(verbatim: NativeNameMask.name(plan.debt.definition.name, hidden: hidden))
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
