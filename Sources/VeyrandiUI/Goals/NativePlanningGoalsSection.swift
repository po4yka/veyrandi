#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanningGoalsSection: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var figures: [EntityID<SavingsGoal>: NativeGoalRowFigure] = [:]

        var body: some View {
            Group {
                if let planning = ledger.book?.planning {
                    let active = planning.goals.filter { goal in
                        goal.metadata.state.isActive
                            && planning.targets.first { $0.id == goal.target.id }?.metadata.state.isActive == true
                    }
                    let ids = Set(active.map(\.id))
                    let archived = planning.goals.filter { !ids.contains($0.id) }
                    if !active.isEmpty { block(active, header: "Goals", figures: true) }
                    if !archived.isEmpty { block(archived, header: "Archived goals", figures: false) }
                }
            }
            .task(
                id: Key(
                    basis: ledger.financialRead?.basis, today: ledger.financialDay(referenceDate),
                    rates: currency?.value?.activeRates ?? [])
            ) {
                await reload()
            }
        }

        private func block(_ goals: [SavingsGoal], header: LocalizedStringKey, figures shown: Bool) -> some View {
            Section {
                ForEach(goals, id: \.id) { goal in
                    NavigationLink(
                        value: ShellRoute.goal(
                            root: .planning, spaceID: ledger.spaceID.rawValue, goalID: goal.id.rawValue)
                    ) {
                        NativeGoalRowLabel(
                            name: NativePlanningOwnerLabel.text(
                                ledger.book?.planning.targets.first { $0.id == goal.target.id }?.name ?? "",
                                kind: .goal, hidden: hidden, locale: locale),
                            figure: shown ? figures[goal.id] : nil)
                    }
                    .accessibilityIdentifier("native.goal.row.\(goal.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell(header).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func reload() async {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                !read.ledger.planning.goals.isEmpty
            else {
                figures = [:]
                return
            }
            let rates = currency?.value?.activeRates ?? []
            let result = await offMainActor { NativeGoalAnalysis.rowFigures(read: read, cutoff: today, rates: rates) }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { figures = result }
        }

        private struct Key: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }
    }
#endif
