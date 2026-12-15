#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewBudgetRows: View {
        let budgets: [NativeOverviewBudget]
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var bars: NativeBudgetBars = [:]

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(budgets, id: \.id) { budget in
                    NavigationLink(
                        value: ShellRoute.budget(
                            root: .overview, spaceID: ledger.spaceID.rawValue, budgetID: budget.id.rawValue)
                    ) {
                        label(budget)
                    }
                }
            }
            .budgetBars($bars, today: today)
        }

        @ViewBuilder private func label(_ budget: NativeOverviewBudget) -> some View {
            let name = hidden ? Localizer(locale: locale)("Budget") : budget.name
            if let shares = bars[budget.id] {
                NativeBudgetRowLabel(name: name, shares: shares)
            } else {
                Text(verbatim: name)
            }
        }

    }
#endif
