#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum OverviewPresentation {
        static func money(_ quantity: ExactQuantity?) -> Money? {
            guard let quantity, case let .money(currency) = quantity.unit else { return nil }
            return quantized(quantity, currency: currency)?.money
        }

        private static func quantized(_ quantity: ExactQuantity, currency: Currency) -> QuantizedMoney? {
            do {
                return try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
            } catch {
                NativeFailureLog.record("overview money quantize", error)
                return nil
            }
        }

        static func chartCategories(_ categories: [NativeOverviewCategory]) -> [NativeOverviewCategory]? {
            do {
                return try NativeOverviewProjection.chartCategories(categories)
            } catch {
                NativeFailureLog.record("overview chart categories", error)
                return nil
            }
        }

        static func spoken(_ money: Money, estimated: Bool, locale: Locale, signed: Bool = false) -> String {
            let localizer = Localizer(locale: locale)
            let value = localizer.spokenMoney(money, signed: signed)
            return estimated ? localizer("About \(value)") : value
        }

        static func wasRounded(_ quantity: ExactQuantity?) -> Bool {
            guard let quantity, case .money(let currency) = quantity.unit else { return false }
            return quantized(quantity, currency: currency)?.quantization.wasRounded == true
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

        static func month(containing date: Date) -> FinancialDateRange? {
            guard let day = NativeFinancialDay.from(date) else { return nil }
            do {
                return try NativeStoryMonth(containing: day).period
            } catch {
                NativeFailureLog.record("overview month period", error)
                return nil
            }
        }

        static func adjacentMonth(to date: Date, step: Int) -> Date? {
            guard let day = NativeFinancialDay.from(date) else { return nil }
            let month = NativeStoryMonth(containing: day)
            do {
                let next = try step < 0 ? month.previous() : month.next()
                return next.displayDate(in: .current)
            } catch {
                NativeFailureLog.record("overview adjacent month", error)
                return nil
            }
        }

        static func monthLabel(_ date: Date, locale: Locale) -> String {
            let style = Date.FormatStyle(
                locale: locale, calendar: Calendar(identifier: .gregorian), timeZone: .current)
            return date.formatted(style.year().month(.abbreviated))
        }

        static func coveredPeriod(_ query: NativeOverviewQuery) -> FinancialDateRange {
            let end = min(query.period.end, query.today)
            return FinancialDateRange(checkedStart: query.period.start, end: end) ?? query.period
        }

        static func period(_ period: FinancialDateRange, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(period.start),
                let last = NativeFinancialDay.display(period.end)
            else { return Localizer(locale: locale)("Unavailable") }
            return Date.IntervalFormatStyle(date: .abbreviated, time: .omitted, locale: locale).format(first..<last)
        }
    }

    extension NativeOverviewSnapshot {
        func overviewDifferenceSummary(hidden: Bool, locale: Locale) -> DifferenceSummary? {
            do {
                return try differenceSummary(hidden: hidden, locale: locale)
            } catch {
                NativeFailureLog.record("overview difference summary", error)
                return nil
            }
        }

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
            self.category(category.color)
        }

        static func category(_ color: CategoryColor?) -> Color {
            let role: String
            switch color {
            case .housing: role = "Housing"
            case .eating: role = "Eating"
            case .fees: role = "Fees"
            case .groceries: role = "Groceries"
            case .transport: role = "Transport"
            case .travel: role = "Travel"
            case .subscriptions: role = "Subs"
            case .health: role = "Health"
            case nil: role = "Uncat"
            }
            return Color("OverviewCategory" + role, bundle: .module)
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
