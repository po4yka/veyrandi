#if os(iOS)
    import VeyrandiApplication
    import VeyrandiCore

    struct WorkDays {
        enum Choice: Hashable {
            case cost(NativeOverviewCategoryKey?)
            case difference
        }

        struct Part {
            let category: NativeOverviewCategory
            let time: (shown: String, spoken: String)
            let amount: ExactQuantity?
            let days: Double
        }

        let thread: WorkThread
        let parts: [Part]
        let isSplit: Bool
        let spent: WorkTime
        let earned: WorkTime?
        let difference: WorkTime?
        let line: String?
        let differenceAmount: ExactQuantity?
        let isDeficit: Bool

        var choices: [Choice] {
            let costs = isSplit ? parts.map { Choice.cost($0.category.selectionKey) } : [.cost(nil)]
            return (thread.parts.isEmpty ? [] : costs) + (thread.left > 0 ? [.difference] : [])
        }

        func part(_ key: NativeOverviewCategoryKey?) -> Part? { parts.first { $0.category.selectionKey == key } }

        static func spent(_ report: NativeAnalyticsReport, _ figures: FigureRenderer) -> WorkTime? {
            NativeAnalyticsHours.of(report, figures).flatMap { spent($0, report, figures) }
        }

        private static func spent(
            _ hours: NativeAnalyticsHours, _ report: NativeAnalyticsReport, _ figures: FigureRenderer
        ) -> WorkTime? {
            guard let expense = hours.expense, !expense.isNegative else { return nil }
            return figures.workTime(
                expense, estimated: report.estimate.expense, inWorkDays: countsInWorkDays(hours))
        }

        private static func countsInWorkDays(_ hours: NativeAnalyticsHours) -> Bool {
            NativeLifeTime.countsInWorkDays([hours.expense, hours.income])
        }

        init?(_ report: NativeAnalyticsReport, _ figures: FigureRenderer) {
            guard let hours = NativeAnalyticsHours.of(report, figures),
                let spent = Self.spent(hours, report, figures), let expense = hours.expense,
                let spentDays = Self.days(expense)
            else { return nil }
            let inWorkDays = Self.countsInWorkDays(hours)
            self.spent = spent
            earned = hours.income.flatMap {
                $0.isPositive
                    ? figures.workTime($0, estimated: report.estimate.income, inWorkDays: inWorkDays) : nil
            }
            let gap = earned == nil ? nil : hours.difference.flatMap { NativeLifeTime.isUnderOneMinute($0) ? nil : $0 }
            isDeficit = gap?.isNegative ?? false
            difference = figures.workTime(
                isDeficit ? NativeLifeTime.difference(.zero, gap) : gap, estimated: report.estimate.difference,
                inWorkDays: inWorkDays)
            differenceAmount = NativeLifeTime.follows(gap, report.difference?.value) == nil ? nil : report.difference
            let parts = Self.parts(report, hours, figures)
            self.parts = parts
            isSplit = !parts.isEmpty && parts.allSatisfy { $0.days >= 0 }
            let thread = WorkThread(
                earned: gap == nil ? nil : hours.income.flatMap(Self.days),
                parts: expense.isZero ? [] : isSplit ? parts.map(\.days) : [spentDays])
            self.thread = thread
            line = figures.line(of: thread.pass)
        }

        private static func parts(
            _ report: NativeAnalyticsReport, _ hours: NativeAnalyticsHours, _ figures: FigureRenderer
        ) -> [Part] {
            let costs = report.categories.compactMap { category in
                category.hours(in: hours.categories, among: []).map { (category: category, hours: $0) }
            }
            let ranked = NativeOverviewCategory.inTime(costs.map(\.category), hours: costs.map(\.hours))
            guard costs.count == report.categories.count,
                let groups = NativeOverviewProjection.chartCategoriesIfAvailable(ranked.map(\.category))
            else { return [] }
            let inWorkDays = countsInWorkDays(hours)
            let parts = groups.compactMap { group -> Part? in
                guard let time = group.hours(in: hours.categories, among: groups), let days = days(time),
                    let text = figures.workTime(time, estimated: group.isEstimated, inWorkDays: inWorkDays)?.text
                else { return nil }
                let follows = NativeLifeTime.follows(time, group.amount.value) != nil
                return Part(category: group, time: text, amount: follows ? group.amount : nil, days: days)
            }
            return parts.count == groups.count ? parts : []
        }

        private static func days(_ hours: ExactRational) -> Double? {
            OverviewChartGeometry.number(hours).map { $0 / 8 }
        }
    }
#endif
