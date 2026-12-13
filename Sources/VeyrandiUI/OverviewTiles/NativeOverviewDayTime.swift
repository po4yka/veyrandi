#if os(iOS)
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewDayTime {
        let spent: (shown: String, spoken: String)
        let income: (shown: String, spoken: String)
        let parts: [(shown: String, spoken: String)?]
        let hours: (spent: ExactRational, income: ExactRational)
    }

    extension NativeOverviewDay {
        func time(_ figures: FigureRenderer, parts: [NativeOverviewCategory] = []) -> NativeOverviewDayTime? {
            guard complete else { return nil }
            let shown = parts.indices.filter { parts[$0].complete }
            guard let times = figures.block({ FigureBlock(entries: entries($0.flow(life.parts), parts, shown: shown)) })
            else { return nil }
            var partTexts = [(shown: String, spoken: String)?](repeating: nil, count: parts.count)
            for (offset, index) in shown.enumerated() { partTexts[index] = times[offset + 2].text }
            return .init(
                spent: times[0].text, income: times[1].text, parts: partTexts, hours: (times[0].hours, times[1].hours))
        }

        private func entries(
            _ flow: NativeLifeTimeFlow, _ parts: [NativeOverviewCategory], shown: [Int]
        ) -> [FigureEntry] {
            let totals = [
                FigureEntry(
                    hours: life.expenseComplete ? flow.expense : nil, money: netSpending.value, as: .level,
                    estimated: expenseEstimated),
                FigureEntry(
                    hours: life.incomeComplete ? flow.income : nil, money: income.value, as: .income,
                    estimated: incomeEstimated),
            ]
            return totals
                + shown.map {
                    FigureEntry(
                        hours: parts[$0].hours(in: flow.categories, among: parts), money: parts[$0].amount.value,
                        as: .level, estimated: parts[$0].isEstimated)
                }
        }
    }

    extension NativeOverviewTile {
        typealias WeekTimes = (
            total: (shown: String, spoken: String), change: (hours: ExactRational, shown: String, spoken: String)?
        )

        static func weekTimes(
            _ current: NativeLifeTimeFlow?, _ previous: NativeLifeTimeFlow?,
            money: (total: ExactRational?, change: ExactRational?),
            estimates: NativeSpendingEstimates, figures: FigureRenderer
        ) -> WeekTimes? {
            let total = FigureEntry(
                hours: current?.expense, money: money.total, as: .level, estimated: estimates.current)
            guard let money = money.change else { return figures.text(total).map { ($0, nil) } }
            let change = NativeLifeTime.difference(current?.expense, previous?.expense)
            guard let change,
                let texts = figures.texts([
                    total, FigureEntry(hours: change, money: money, as: .change, estimated: estimates.change),
                ])
            else { return nil }
            return (texts[0], (change, texts[1].shown, texts[1].spoken))
        }
    }
#endif
