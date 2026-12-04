#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewDailyTime: Equatable {
        struct Input: Hashable {
            let days: [NativeOverviewDay]
            let basis: NativeLifeTime?
        }

        let input: Input
        let axis: NativeChartTimeAxis
        let plotted: [FinancialDate: Double]
        let hoursPerMoney: Double

        init?(days: [NativeOverviewDay], figures: FigureRenderer) {
            guard let basis = figures.basis else { return nil }
            input = Input(days: days, basis: basis)
            var hours: [FinancialDate: Double] = [:]
            var money = 0.0
            for day in days where day.canSelect && day.complete {
                guard let amount = OverviewChartGeometry.value(day.netSpending),
                    let value = OverviewPresentation.money(day.netSpending).flatMap({
                        figures.hours($0, on: day.date)
                    })
                else { return nil }
                hours[day.date] = value
                money += abs(amount)
            }
            let axis = NativeChartTimeAxis(largest: Array(hours.values))
            self.axis = axis
            plotted = hours.mapValues(axis.plotted)
            let total = hours.values.map(abs).reduce(0, +)
            hoursPerMoney = money == 0 ? 0 : total / money
        }
    }
#endif
