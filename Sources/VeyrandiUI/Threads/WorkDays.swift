#if os(iOS)
    import VeyrandiApplication
    import VeyrandiCore

    struct WorkDays {
        enum Choice: Hashable {
            case cost(NativeOverviewCategoryKey?)
            case difference
        }

        struct Part {
            let category: NativeOverviewCategory?
            let time: (shown: String, spoken: String)
        }

        let thread: WorkThread
        let parts: [Part]
        let spent: FigureTime
        let earned: FigureTime?
        let difference: FigureTime?
        let isDeficit: Bool

        var choices: [Choice] {
            parts.map { .cost($0.category?.selectionKey) } + (thread.left > 0 ? [.difference] : [])
        }

        init?(_ report: NativeAnalyticsReport, _ figures: FigureRenderer) {
            let time = { (hours: ExactRational?, money: ExactRational?, estimated: Bool) in
                figures.times([FigureEntry(hours: hours, money: money, as: .level, estimated: estimated)])?.first
            }
            guard let hours = NativeAnalyticsHours.of(report, figures), let expense = report.expense?.value,
                !expense.isNegative, let spent = time(hours.expense, expense, report.estimate.expense),
                let spentDays = Self.days(spent.hours)
            else { return nil }
            self.spent = spent
            let income = report.income?.value.isPositive == true ? report.income?.value : nil
            earned = income.flatMap { time(hours.income, $0, report.estimate.income) }
            let gap = earned == nil ? nil : report.difference?.value
            let deficit = gap?.isNegative ?? false
            let magnitude = { (value: ExactRational?) in deficit ? NativeLifeTime.difference(.zero, value) : value }
            difference = gap.flatMap { time(magnitude(hours.difference), magnitude($0), report.estimate.difference) }
            isDeficit = deficit && difference != nil
            let earnedDays = difference == nil ? nil : earned.flatMap { Self.days($0.hours) }
            let block = hours.spectrum(
                report.categories, total: report.expense, estimated: report.estimate.expense, figures)
            let groups = (block?.groups ?? []).compactMap { group -> (part: Part, days: Double)? in
                guard let time = block?.parts[group.selectionKey],
                    let days = block?.hours[group.selectionKey].flatMap(Self.days), days >= 0
                else { return nil }
                return (Part(category: group, time: time), days)
            }
            if !groups.isEmpty, groups.count == block?.groups.count {
                parts = groups.map(\.part)
                thread = WorkThread(earned: earnedDays, parts: groups.map(\.days))
            } else {
                parts = expense.isZero ? [] : [Part(category: nil, time: spent.text)]
                thread = WorkThread(earned: earnedDays, parts: expense.isZero ? [] : [spentDays])
            }
        }

        private static func days(_ hours: ExactRational) -> Double? {
            OverviewChartGeometry.number(hours).map { $0 / 8 }
        }
    }
#endif
