#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum OverviewPresentation {
        static func money(_ quantity: ExactQuantity?) -> Money? {
            guard let quantity, case let .money(currency) = quantity.unit else { return nil }
            return try? MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)).money
        }

        static func spoken(_ money: Money, estimated: Bool, locale: Locale, signed: Bool = false) -> String {
            let localizer = Localizer(locale: locale)
            let value = localizer.spokenMoney(money, signed: signed)
            return estimated ? localizer("About \(value)") : value
        }

        static func wasRounded(_ quantity: ExactQuantity?) -> Bool {
            guard let quantity, case .money(let currency) = quantity.unit else { return false }
            return (try? MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)))?
                .quantization.wasRounded == true
        }

        static func geometry(_ quantity: ExactQuantity?) -> Double {
            OverviewChartGeometry.value(quantity) ?? 0
        }

        static func geometry(_ money: Money?) -> Double {
            money.map { NSDecimalNumber(decimal: $0.amount.decimalValue).doubleValue } ?? 0
        }

        static func percentage(_ value: ExactDecimal?, locale: Locale, compact: Bool = false) -> String {
            guard let value else { return Localizer(locale: locale)("Unavailable") }
            let number = value.decimalValue.formatted(
                .number.locale(locale).precision(.fractionLength(compact ? 0 : 2))
            )
            return number + (locale.language.languageCode?.identifier == "ru" ? "\u{202F}%" : "%")
        }

        static func month(containing date: Date, calendar: Calendar = .current) -> FinancialDateRange? {
            guard let interval = calendar.dateInterval(of: .month, for: date),
                let first = NativeFinancialDay.from(interval.start),
                let last = NativeFinancialDay.from(interval.end.addingTimeInterval(-1))
            else { return nil }
            return try? .init(start: first, end: last)
        }

        static func coveredPeriod(_ query: NativeOverviewQuery) -> FinancialDateRange {
            (try? .init(start: query.period.start, end: min(query.period.end, query.today))) ?? query.period
        }

        static func period(_ period: FinancialDateRange, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(period.start),
                let last = NativeFinancialDay.display(period.end)
            else { return Localizer(locale: locale)("Unavailable") }
            return Date.IntervalFormatStyle(date: .abbreviated, time: .omitted, locale: locale).format(first..<last)
        }
    }

    extension NativeOverviewSnapshot {
        func overviewEstimate(_ quantity: ExactQuantity?) -> Bool {
            reportUsesConversion || OverviewPresentation.wasRounded(quantity)
        }
    }

    struct OverviewAmount: View {
        let money: Money?
        var prominent = false
        var signed = false
        var estimated = false
        @ScaledMetric(relativeTo: .body) private var bodyPointSize = 17
        @ScaledMetric(relativeTo: .title) private var titlePointSize = 28
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        init(money: Money?, prominent: Bool = false, signed: Bool = false, estimated: Bool = false) {
            self.money = money
            self.prominent = prominent
            self.signed = signed
            self.estimated = estimated
        }

        var body: some View {
            Group {
                if hidden {
                    Text(verbatim: "••••").accessibilityLabel(Text.shell("Amounts are hidden"))
                } else if let money {
                    Text(
                        verbatim: (estimated ? "≈\u{00A0}" : "")
                            + Localizer(locale: locale).money(money, signed: signed)
                    )
                } else {
                    Text.shell("Unavailable")
                }
            }
            .font(prominent ? .title.bold() : .body)
            .foregroundStyle(.primary)
            .monospacedDigit()
            .accessibilityLabel(Text(verbatim: spoken))
            .lineLimit(1).minimumScaleFactor(prominent ? min(1, bodyPointSize / titlePointSize) : 1)
        }
    }

    private extension OverviewAmount {
        var spoken: String {
            if hidden { return Localizer(locale: locale)("Amounts are hidden") }
            guard let money else { return Localizer(locale: locale)("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: signed)
        }
    }

    struct OverviewSectionTitle: View {
        let key: String
        var showsChevron = true
        var body: some View {
            HStack {
                Text.shell(LocalizedStringKey(key)).font(.title2.bold())
                if showsChevron {
                    Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }

    struct OverviewColors {
        static var secondaryLabel: Color {
            Color("ShellSecondaryLabel", bundle: .module)
        }

        let palette: NativePalette
        var prefix: String {
            ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "")
        }

        var ink: Color {
            Color(prefix + "ChartInk", bundle: .module)
        }

        var neutral: Color {
            Color(prefix + "ChartNeutral", bundle: .module)
        }

        var positive: Color {
            Color("OverviewPositive", bundle: .module)
        }

        var negative: Color {
            Color("OverviewNegative", bundle: .module)
        }

        static func category(_ category: NativeOverviewCategory) -> Color {
            self.category(id: category.categoryID)
        }

        /// The identity color of a category by id; `nil` is Uncategorized. One mapping serves the Overview rows,
        /// the charts, and the budget bars, so one category keeps one color on every surface.
        static func category(id: EntityID<VeyrandiCore.Category>?) -> Color {
            guard let id else {
                return Color("OverviewCategoryUncat", bundle: .module)
            }
            let roles = ["Housing", "Groceries", "Eating", "Transport", "Health", "Subs", "Travel", "Fees"]
            // Stable across periods, ordering, processes, and locale changes.
            let index = id.rawValue.uuidString.utf8.reduce(0) { ($0 * 31 + Int($1)) % roles.count }
            return Color("OverviewCategory" + roles[index], bundle: .module)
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
            default: "square.grid.2x2"
            }
        }

        var isOverviewTile: Bool {
            [.week, .topSpending, .netWorth, .liabilities, .assets, .goals].contains(self)
        }
    }
#endif
