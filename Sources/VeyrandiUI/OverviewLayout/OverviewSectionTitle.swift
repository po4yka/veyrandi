#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct OverviewSectionTitle: View {
        let key: String
        var showsChevron = true

        var body: some View {
            HStack(spacing: 10) {
                Text.shell(LocalizedStringKey(key)).font(Font.allo(.body, weight: .medium)).foregroundStyle(
                    Color.primary)
                if showsChevron {
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(
                        OverviewColors.secondaryLabel
                    )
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

        var isFactRow: Bool { [.netWorth, .liabilities, .assets, .goals].contains(self) }

        var isOverviewTile: Bool {
            NativeLongevityOverview.tiles.contains(self)
        }
    }
#endif
