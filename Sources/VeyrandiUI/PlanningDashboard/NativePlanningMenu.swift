#if os(iOS)
    import SwiftUI

    struct NativePlanningMenu {
        let hasBudget: Bool
        let canCreate: Bool
        let budget: () -> Void
        let cashBudget: () -> Void
        let subscription: () -> Void
        let repeating: () -> Void
        let goal: () -> Void
        let purchase: () -> Void
        let expense: () -> Void
        let trip: () -> Void
    }

    extension EnvironmentValues {
        @Entry var planningMenu: NativePlanningMenu?
    }

    struct NativePlanningMenuItems: View {
        let menu: NativePlanningMenu

        var body: some View {
            item(
                menu.hasBudget ? "New budget" : "Set a budget", symbol: "chart.pie", id: "native.budget.new",
                menu.budget)
            item("New goal", symbol: "flag", id: "native.goal.new", menu.goal)
            item("Add subscription", symbol: "repeat", id: "native.subscription.new", menu.subscription)
            item(
                "New repeating payment or income", symbol: "calendar.badge.plus", id: "native.repeating.new",
                menu.repeating)
            item("New cash budget", symbol: "banknote", id: "native.budget.cash.new", menu.cashBudget)
            item("New purchase", symbol: "bag", id: "native.planning.more.purchase", menu.purchase)
            item("New planned expense", symbol: "calendar", id: "native.planning.more.expense", menu.expense)
            item("New trip or event", symbol: "suitcase", id: "native.planning.more.trip", menu.trip)
        }

        private func item(
            _ title: LocalizedStringKey, symbol: String, id: String, _ action: @escaping () -> Void
        ) -> some View {
            rootMenuItem(title, symbol: symbol, id: id, action)
                .disabled(!menu.canCreate).nativeWriteControl()
        }
    }
#endif
