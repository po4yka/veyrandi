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
            guard complete, let flow = figures.measure({ $0.flow(life.parts) }) else { return nil }
            let shown = parts.indices.filter { parts[$0].complete }
            let entries =
                [
                    FigureEntry(
                        hours: life.expenseComplete ? flow.expense : nil, money: netSpending.value, as: .level,
                        estimated: isEstimated),
                    FigureEntry(
                        hours: life.incomeComplete ? flow.income : nil, money: income.value, as: .income,
                        estimated: isEstimated),
                ]
                + shown.map {
                    FigureEntry(
                        hours: parts[$0].hours(in: flow.categories, among: parts), money: parts[$0].amount.value,
                        as: .level, estimated: parts[$0].isEstimated)
                }
            guard let times = figures.times(entries) else { return nil }
            var partTexts = [(shown: String, spoken: String)?](repeating: nil, count: parts.count)
            for (offset, index) in shown.enumerated() { partTexts[index] = times[offset + 2].text }
            return .init(
                spent: times[0].text, income: times[1].text, parts: partTexts, hours: (times[0].hours, times[1].hours))
        }
    }
#endif
