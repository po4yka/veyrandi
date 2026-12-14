#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewReadoutTime: FigureModel {
        struct Estimates {
            var expense = false
            var income = false
            var average = false
            var difference = false
        }

        private let life: NativeLifeTimeReportParts
        private let flow: NativeLifeTimeFlow
        private let query: NativeOverviewQuery
        private let totals: (expense: ExactRational, income: ExactRational, difference: ExactRational)

        init?(_ snapshot: NativeOverviewSnapshot, basis: FigureBasis?) {
            guard let basis, let report = snapshot.report.value else { return nil }
            self.init(
                life: NativeLifeTimeReportParts(report: report), basis: basis, query: snapshot.query,
                totals: (report.totals.netSpending.value, report.totals.income.value, report.totals.savings.value))
        }

        init(
            life: NativeLifeTimeReportParts, basis: FigureBasis, query: NativeOverviewQuery,
            totals: (expense: ExactRational, income: ExactRational, difference: ExactRational)
        ) {
            self.life = life
            self.query = query
            self.totals = totals
            flow = basis.flow(life.parts.filter { query.period.contains($0.date) })
        }

        func month(_ figures: FigureRenderer, estimates: Estimates = .init()) -> [(shown: String, spoken: String)]? {
            let expense = life.expenseComplete ? flow.expense : nil
            let income = life.incomeComplete ? flow.income : nil
            return figures.texts([
                FigureEntry(hours: expense, money: totals.expense, as: .level, estimated: estimates.expense),
                FigureEntry(hours: income, money: totals.income, as: .income, estimated: estimates.income),
                FigureEntry(
                    hours: average(expense), money: average(totals.expense), as: .level,
                    estimated: estimates.average),
                FigureEntry(
                    hours: NativeLifeTime.difference(income, expense), money: totals.difference, as: .change,
                    estimated: estimates.difference),
            ])
        }

        func categories() -> [EntityID<VeyrandiCore.Category>?: ExactRational] {
            life.expenseComplete ? flow.categories : [:]
        }

        private func average(_ amount: ExactRational?) -> ExactRational? {
            let last = min(query.period.end, query.today)
            guard let amount, last >= query.period.start else { return nil }
            let days = ExactRational(ExactDecimal(integer: Int64(query.period.start.days(to: last) + 1)))
            do {
                return try amount.divided(by: days)
            } catch {
                NativeFailureLog.record("overview readout average", error)
                return nil
            }
        }
    }
#endif
