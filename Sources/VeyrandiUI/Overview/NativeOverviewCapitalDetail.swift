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
                if let date = NativeFinancialDay.display(snapshot.capital.asOf) {
                    Text(date, format: .dateTime.day().month().year())
                }
                let positions = liabilities ? snapshot.capital.liabilities : snapshot.capital.assets
                if positions.isEmpty {
                    Text.shell("Add source data to see this block.")
                    NativeOverviewCreationAction(destination: .capital, key: "Open section")
                }
                ForEach(positions, id: \.id) { position in
                    NavigationLink {
                        destination(position)
                    } label: {
                        HStack {
                            Text(verbatim: hidden ? Localizer(locale: locale)("Account") : position.name)
                            Spacer()
                            OverviewAmount(money: position.amount, estimated: position.isEstimated)
                        }
                    }
                }
                if !snapshot.capital.gaps.isEmpty {
                    Text.shell("Some values are unavailable. Open the source to check its basis.")
                }
            }
            .navigationTitle(Text.shell(liabilities ? "Liabilities" : "Assets")).toolbarTitleDisplayMode(.inline)
        }

        @ViewBuilder private func destination(_ position: NativeOverviewPosition) -> some View {
            if let unitID = position.accountUnitID {
                NativeAccountDetail(spaceID: ledger.spaceID.rawValue, unitID: unitID.rawValue)
            } else if let debtID = position.debtID {
                NativeDebtDetail(debtID: debtID)
            } else if let holdingID = position.holdingID {
                NativeInvestmentDetail(positionID: holdingID)
            }
        }
    }

    struct NativeOverviewCapitalHistory: View {
        let snapshot: NativeOverviewSnapshot
        var body: some View {
            List {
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
                history
            }
            .navigationTitle(Text.shell("Net worth")).toolbarTitleDisplayMode(.inline)
        }

        private var history: some View {
            ForEach(snapshot.capital.monthly, id: \.date) { point in
                Section {
                    LabeledContent {
                        OverviewAmount(money: point.assets, estimated: point.isEstimated)
                    } label: {
                        Text.shell("Assets")
                    }
                    LabeledContent {
                        OverviewAmount(money: point.liabilities, estimated: point.isEstimated)
                    } label: {
                        Text.shell("Liabilities")
                    }
                    LabeledContent {
                        OverviewAmount(money: point.netWorth, estimated: point.isEstimated)
                    } label: {
                        Text.shell("Net worth")
                    }
                    LabeledContent {
                        OverviewAmount(money: point.change, signed: true, estimated: point.isEstimated)
                    } label: {
                        Text.shell("Change")
                    }
                } header: {
                    if let date = NativeFinancialDay.display(point.date) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                }
            }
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

        private func isCashBudget(_ id: EntityID<Budget>) -> Bool {
            ledger.book?.planning.budgets.first { $0.budget.id == id }?.budget.definition.mode == .cashAssignment
        }

        @ViewBuilder private var content: some View {
            switch kind {
            case .capital:
                NavigationLink {
                    NativeOverviewCapitalHistory(snapshot: snapshot)
                } label: {
                    OverviewAmount(
                        money: snapshot.capital.netWorth, prominent: true, estimated: snapshot.capital.isEstimated)
                }
            case .budget:
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(snapshot.budgets, id: \.id) { budget in
                        NavigationLink {
                            if isCashBudget(budget.id) {
                                NativeCashBudgetDetail(budgetID: budget.id)
                            } else {
                                NativeBudgetDetail(budgetID: budget.id)
                            }
                        } label: {
                            Text(verbatim: hidden ? Localizer(locale: locale)("Budget") : budget.name)
                        }
                    }
                }
                if snapshot.budgets.isEmpty {
                    creationButton("New budget")
                }
            case .subscriptions:
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(ledger.book?.planning.subscriptions ?? [], id: \.subscription.id) { plan in
                        NavigationLink {
                            NativeSubscriptionDetail(ownerID: plan.subscription.id)
                        } label: {
                            Text(
                                verbatim: hidden ? Localizer(locale: locale)("Subscription") : plan.subscription.name
                            )
                        }
                    }
                }
                creationButton("New subscription")
            case .debt:
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                        NavigationLink {
                            NativeDebtDetail(debtID: plan.debt.id)
                        } label: {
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
