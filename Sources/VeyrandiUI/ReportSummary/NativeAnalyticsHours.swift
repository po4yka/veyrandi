#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsTimeBlock {
        let total: (shown: String, spoken: String)
        let parts: [NativeOverviewCategoryKey: (shown: String, spoken: String)]
        var groups: [NativeOverviewCategory] = []
        var hours: [NativeOverviewCategoryKey: ExactRational] = [:]
        var percents: [NativeOverviewCategoryKey: ExactDecimal] = [:]
    }

    struct NativeAnalyticsHours: FigureModel {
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

        static func of(_ report: NativeAnalyticsReport, _ figures: FigureRenderer) -> Self? {
            figures.measure {
                .init(
                    report.life.parts, incomeComplete: report.life.incomeComplete,
                    expenseComplete: report.life.expenseComplete, basis: $0)
            }
        }

        static func of(
            _ report: NativeAnalyticsReport, period: FinancialDateRange, _ figures: FigureRenderer
        ) -> Self? {
            figures.measure {
                .init(
                    report.life.parts.filter { period.start <= $0.date && $0.date <= period.end },
                    incomeComplete: report.life.incomeComplete, expenseComplete: report.life.expenseComplete,
                    basis: $0)
            }
        }

        func entries(
            money: (income: ExactQuantity?, expense: ExactQuantity?, difference: ExactQuantity?),
            estimated: NativeAnalyticsEstimate
        ) -> [FigureEntry] {
            [
                FigureEntry(hours: income, money: money.income?.value, as: .income, estimated: estimated.income),
                FigureEntry(hours: expense, money: money.expense?.value, as: .level, estimated: estimated.expense),
                FigureEntry(
                    hours: difference, money: money.difference?.value, as: .change, estimated: estimated.difference),
            ]
        }

        func texts(
            _ figures: FigureRenderer,
            money: (income: ExactQuantity?, expense: ExactQuantity?, difference: ExactQuantity?),
            estimated: NativeAnalyticsEstimate
        ) -> [(shown: String, spoken: String)]? {
            figures.texts(entries(money: money, estimated: estimated))
        }

        static func periods(
            _ report: NativeAnalyticsReport, _ figures: FigureRenderer
        ) -> [[(shown: String, spoken: String)]]? {
            var entries: [FigureEntry] = []
            for row in report.rows {
                guard let hours = of(report, period: row.period, figures) else { return nil }
                entries += hours.entries(money: (row.income, row.expense, row.difference), estimated: row.estimate)
            }
            guard !entries.isEmpty, let texts = figures.texts(entries) else { return nil }
            return stride(from: 0, to: texts.count, by: 3).map { Array(texts[$0..<($0 + 3)]) }
        }

        func spectrum(
            _ categories: [NativeOverviewCategory], total: ExactQuantity?, estimated: Bool, _ figures: FigureRenderer
        ) -> NativeAnalyticsTimeBlock? {
            guard
                let all = figures.ranked(
                    categories, hours: categories.map { $0.hours(in: self.categories, among: []) }),
                let groups = NativeOverviewProjection.chartCategoriesIfAvailable(all.map(\.category))
            else { return nil }
            let parts = groups.map { $0.hours(in: self.categories, among: groups) }
            guard
                let total = figures.times([
                    FigureEntry(hours: expense, money: total?.value, as: .level, estimated: estimated)
                ]),
                let ranked = figures.ranked(groups, hours: parts)
            else { return nil }
            return NativeAnalyticsTimeBlock(
                total: total[0].text,
                parts: Dictionary(ranked.map { ($0.category.selectionKey, $0.time.text) }) { first, _ in first },
                groups: ranked.map(\.category),
                hours: Dictionary(ranked.map { ($0.category.selectionKey, $0.time.hours) }) { first, _ in first },
                percents: Dictionary(
                    ranked.compactMap { item in item.category.compactPercent.map { (item.category.selectionKey, $0) } }
                ) { first, _ in first })
        }
    }
#endif
