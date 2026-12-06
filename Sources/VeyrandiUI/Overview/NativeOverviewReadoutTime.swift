#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewReadoutTime {
        private let life: NativeLifeTimeReportParts
        private let week: NativeLifeTimeReportParts
        private let basis: NativeLifeTime
        private let query: NativeOverviewQuery
        private let totals: (expense: ExactRational, income: ExactRational, difference: ExactRational)
        private let days: [NativeOverviewDay]

        init?(_ snapshot: NativeOverviewSnapshot, basis: NativeLifeTime?) {
            guard let basis, let report = snapshot.report.value else { return nil }
            self.init(
                life: NativeLifeTimeReportParts(report: report), week: snapshot.week.life, basis: basis,
                query: snapshot.query,
                money: (
                    (report.totals.netSpending.value, report.totals.income.value, report.totals.savings.value),
                    snapshot.days
                ))
        }

        init(
            life: NativeLifeTimeReportParts, week: NativeLifeTimeReportParts, basis: NativeLifeTime,
            query: NativeOverviewQuery,
            money: (
                totals: (expense: ExactRational, income: ExactRational, difference: ExactRational),
                days: [NativeOverviewDay]
            )
        ) {
            self.life = life
            self.week = week
            self.basis = basis
            self.query = query
            totals = money.totals
            days = money.days
        }

        func month(_ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            let flow = flow(from: query.period.start, to: query.period.end)
            let difference = NativeLifeTime.difference(flow.income, flow.expense)
            guard NativeLifeTime.follows(flow.expense, totals.expense) != nil,
                NativeLifeTime.follows(flow.income, totals.income) != nil,
                NativeLifeTime.follows(difference, totals.difference) != nil
            else { return nil }
            return figures.texts([
                NativeFigure(.hours(flow.expense), as: .level), NativeFigure(.hours(flow.income), as: .income),
                NativeFigure(.hours(average(flow.expense)), as: .level),
                NativeFigure(.hours(difference), as: .change),
            ])
        }

        func day(_ date: FinancialDate, _ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            let flow = flow(from: date, to: date, in: report(on: date))
            guard let money = days.first(where: { $0.date == date }),
                NativeLifeTime.follows(flow.expense, money.netSpending.value) != nil,
                NativeLifeTime.follows(flow.income, money.income.value) != nil
            else { return nil }
            return figures.texts([
                NativeFigure(.hours(flow.expense), as: .level), NativeFigure(.hours(flow.income), as: .income),
            ])
        }

        func categories(on date: FinancialDate? = nil) -> [EntityID<VeyrandiCore.Category>?: ExactRational] {
            let report = date.map(report(on:)) ?? life
            guard report.expenseComplete else { return [:] }
            let start = date ?? query.period.start
            let end = date ?? query.period.end
            return basis.flow(report.parts.filter { start <= $0.date && $0.date <= end }).categories
        }

        private func report(on date: FinancialDate) -> NativeLifeTimeReportParts {
            query.period.contains(date) ? life : week
        }

        private func flow(
            from start: FinancialDate, to end: FinancialDate, in report: NativeLifeTimeReportParts? = nil
        ) -> (expense: ExactRational?, income: ExactRational?) {
            let report = report ?? life
            let flow = basis.flow(report.parts.filter { start <= $0.date && $0.date <= end })
            return (report.expenseComplete ? flow.expense : nil, report.incomeComplete ? flow.income : nil)
        }

        private func average(_ expense: ExactRational?) -> ExactRational? {
            let last = min(query.period.end, query.today)
            guard let expense, last >= query.period.start else { return nil }
            let days = ExactRational(ExactDecimal(integer: Int64(query.period.start.days(to: last) + 1)))
            do {
                return try expense.divided(by: days)
            } catch {
                NativeFailureLog.record("overview readout average", error)
                return nil
            }
        }
    }
#endif
