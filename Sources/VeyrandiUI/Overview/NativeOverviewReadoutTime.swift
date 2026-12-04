#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewReadoutTime {
        private let life: NativeLifeTimeReportParts
        private let basis: NativeLifeTime
        private let query: NativeOverviewQuery

        init?(_ snapshot: NativeOverviewSnapshot, basis: NativeLifeTime?) {
            guard let basis, let report = snapshot.report.value else { return nil }
            life = NativeLifeTimeReportParts(report: report)
            self.basis = basis
            query = snapshot.query
        }

        func month(_ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            let flow = flow(from: query.period.start, to: query.period.end)
            return figures.texts([
                NativeFigure(.hours(flow.expense), as: .cost), NativeFigure(.hours(flow.income), as: .income),
                NativeFigure(.hours(average(flow.expense)), as: .cost),
            ])
        }

        func day(_ date: FinancialDate, _ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            let flow = flow(from: date, to: date)
            return figures.texts([
                NativeFigure(.hours(flow.expense), as: .level), NativeFigure(.hours(flow.income), as: .income),
            ])
        }

        private func flow(from start: FinancialDate, to end: FinancialDate) -> (
            expense: ExactRational?, income: ExactRational?
        ) {
            let flow = basis.flow(life.parts.filter { start <= $0.date && $0.date <= end })
            return (life.expenseComplete ? flow.expense : nil, life.incomeComplete ? flow.income : nil)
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
