#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsTimeBlock {
        let total: (shown: String, spoken: String)
        let parts: [NativeOverviewCategoryKey: (shown: String, spoken: String)]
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

        static func agree(_ time: [ExactRational?], _ money: [ExactQuantity?]) -> Bool {
            zip(time, money).allSatisfy { time, money in
                guard let time, let money else { return true }
                return NativeLifeTime.follows(time, money.value) != nil
            }
        }

        func texts(
            _ figures: FigureRenderer,
            money: (income: ExactQuantity?, expense: ExactQuantity?, difference: ExactQuantity?)
        ) -> [(shown: String, spoken: String)]? {
            guard Self.agree([income, expense, difference], [money.income, money.expense, money.difference]) else {
                return nil
            }
            return figures.texts([
                NativeFigure(.hours(income), as: .income), NativeFigure(.hours(expense), as: .level),
                NativeFigure(.hours(difference), as: .change),
            ])
        }

        func spectrum(
            _ categories: [NativeOverviewCategory], total: ExactQuantity?, _ figures: FigureRenderer
        ) -> NativeAnalyticsTimeBlock? {
            let groups = NativeAnalyticsSpectrum.groups(categories)
            let named = Set(groups.filter { !$0.isOther }.map(\.categoryID))
            let shown = groups.filter(\.complete)
            let rest = self.categories.filter { !named.contains($0.key) }.values
            let other = rest.isEmpty ? nil : rest.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, $1) }
            let parts = shown.map { $0.isOther ? other : self.categories[$0.categoryID] }
            let all = [expense] + parts
            guard Self.agree(all, [total] + shown.map(\.amount)) else { return nil }
            guard let texts = figures.texts(all.map { NativeFigure(.hours($0), as: .level) }) else { return nil }
            let keys = shown.map(\.selectionKey)
            let values = parts.compactMap { $0 }
            let complete = values.count == parts.count
            var percents: [ExactDecimal]?
            do {
                percents = complete ? try NativeOverviewShares.allocate(values, scale: 0) : nil
            } catch {
                NativeFailureLog.record("analytics time shares", error)
            }
            return NativeAnalyticsTimeBlock(
                total: texts[0], parts: Dictionary(zip(keys, texts.dropFirst())) { first, _ in first },
                hours: complete ? Dictionary(zip(keys, values)) { first, _ in first } : [:],
                percents: percents.map { Dictionary(zip(keys, $0)) { first, _ in first } } ?? [:])
        }
    }
#endif
