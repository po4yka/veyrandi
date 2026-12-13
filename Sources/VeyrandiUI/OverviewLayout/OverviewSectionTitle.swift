#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct OverviewSectionTitle: View {
        let key: String
        var showsChevron = true
        @Environment(\.dynamicTypeSize) private var textSize

        private var symbol: String? {
            switch key {
            case "Accounts": "wallet.bifold"
            case "Categories": "chart.pie"
            case "Upcoming": "calendar"
            case "Trips and events": "suitcase.rolling"
            case "Insight": "lightbulb"
            default: nil
            }
        }

        var body: some View {
            HStack(spacing: 10) {
                if let symbol, !textSize.isAccessibilitySize { LumenBadge(symbol: symbol) }
                Text.shell(LocalizedStringKey(key)).font(.title3.weight(.semibold)).foregroundStyle(Color.primary)
                if showsChevron {
                    Image(systemName: "chevron.forward").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }

    extension DashboardBlockKind {
        var overviewKey: String {
            switch self {
            case .cashFlow: "Cash flow"
            case .accounts: "Accounts"
            case .upcomingPayments: "Upcoming"
            case .categories: "Categories"
            case .context: "Trips and events"
            case .insights: "Insight"
            case .capital: "Capital"
            case .plans: "Plans"
            case .budget: "Budgets"
            case .subscriptions: "Subscriptions"
            case .goals: "Savings goals"
            case .debt: "Personal debts"
            case .week: "Week"
            case .topSpending: "Top spending"
            case .netWorth: "Net worth"
            case .liabilities: "Liabilities"
            case .assets: "Assets"
            case .dayCount: "Life-time estimate"
            }
        }

        var overviewID: String {
            switch self {
            case .cashFlow: "cashFlow"
            case .upcomingPayments: "upcomingPayments"
            case .topSpending: "topSpending"
            case .netWorth: "netWorth"
            default: String(describing: self)
            }
        }

        var overviewSymbol: String {
            switch self {
            case .week: "chart.bar"
            case .topSpending: "chart.pie"
            case .netWorth: "chart.bar.xaxis"
            case .liabilities, .debt: "creditcard"
            case .assets, .capital: "building.columns"
            case .goals: "flag"
            case .accounts: "wallet.bifold"
            case .upcomingPayments: "calendar"
            case .context: "suitcase.rolling"
            case .insights: "lightbulb"
            case .dayCount: "ruler"
            default: "square.grid.2x2"
            }
        }

        var isOverviewTile: Bool {
            NativeLongevityOverview.tiles.contains(self)
        }
    }
#endif
