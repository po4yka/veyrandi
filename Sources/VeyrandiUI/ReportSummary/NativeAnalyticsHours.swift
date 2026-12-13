#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsTimeBlock {
        let total: (shown: String, spoken: String)
        let parts: [NativeOverviewCategoryKey: (shown: String, spoken: String)]
        var order: [NativeOverviewCategoryKey] = []
        var hours: [NativeOverviewCategoryKey: ExactRational] = [:]
        var percents: [NativeOverviewCategoryKey: ExactDecimal] = [:]
    }

    struct NativeAnalyticsHours {
        let income: ExactRational?
        let expense: ExactRational?
        let categories: [EntityID<VeyrandiCore.Category>?: ExactRational]

        var difference: ExactRational? { NativeLifeTime.difference(income, expense) }

        init(_ parts: [NativeLifeTimePart], incomeComplete: Bool, expenseComplete: Bool, basis: NativeLifeTime) {
            let flow = basis.flow(parts)
            income = incomeComplete ? flow.income : nil
            expense = expenseComplete ? flow.expense : nil
            categories = expenseComplete ? flow.categories : [:]
        }

        static func of(_ report: NativeAnalyticsReport, _ basis: NativeLifeTime?) -> Self? {
            basis.map {
                .init(
                    report.life.parts, incomeComplete: report.life.incomeComplete,
                    expenseComplete: report.life.expenseComplete, basis: $0)
            }
        }

        static func of(
            _ report: NativeAnalyticsReport, period: FinancialDateRange, _ basis: NativeLifeTime?
        ) -> Self? {
            basis.map {
                .init(
                    report.life.parts.filter { period.start <= $0.date && $0.date <= period.end },
                    incomeComplete: report.life.incomeComplete, expenseComplete: report.life.expenseComplete,
                    basis: $0)
            }
        }

        func texts(
            _ figures: FigureRenderer,
            money: (income: ExactQuantity?, expense: ExactQuantity?, difference: ExactQuantity?),
            estimated: NativeAnalyticsEstimate
        ) -> [(shown: String, spoken: String)]? {
            figures.texts([
                FigureEntry(hours: income, money: money.income?.value, as: .income, estimated: estimated.income),
                FigureEntry(hours: expense, money: money.expense?.value, as: .level, estimated: estimated.expense),
                FigureEntry(
                    hours: difference, money: money.difference?.value, as: .change, estimated: estimated.difference),
            ])
        }

        func spectrum(
            _ categories: [NativeOverviewCategory], total: ExactQuantity?, estimated: Bool, _ figures: FigureRenderer
        ) -> NativeAnalyticsTimeBlock? {
            guard let groups = NativeOverviewProjection.chartCategoriesIfAvailable(categories) else { return nil }
            let parts = groups.map { $0.hours(in: self.categories, among: groups) }
            let entries =
                [FigureEntry(hours: expense, money: total?.value, as: .level, estimated: estimated)]
                + zip(groups, parts).map {
                    FigureEntry(hours: $1, money: $0.amount.value, as: .level, estimated: $0.isEstimated)
                }
            guard let texts = figures.texts(entries), let ranked = figures.ranked(groups, hours: parts) else {
                return nil
            }
            let keys = ranked.map(\.category.selectionKey)
            return NativeAnalyticsTimeBlock(
                total: texts[0],
                parts: Dictionary(zip(groups.map(\.selectionKey), texts.dropFirst())) { first, _ in first },
                order: keys,
                hours: Dictionary(zip(keys, ranked.map(\.time.hours))) { first, _ in first },
                percents: Dictionary(
                    ranked.compactMap { item in item.category.compactPercent.map { (item.category.selectionKey, $0) } }
                ) { first, _ in first })
        }
    }
#endif
