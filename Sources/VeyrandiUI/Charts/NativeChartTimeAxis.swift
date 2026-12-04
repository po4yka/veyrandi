import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeChartTimeAxis: Hashable {
    let unit: NativeLifeTimeUnit

    init(largest hours: [Double]) {
        let size = hours.map(abs).max() ?? 0
        unit = size > 0 && (size * 60).rounded() < 60 ? .minutes : (size * 10).rounded() < 480 ? .hours : .days
    }

    func plotted(_ hours: Double) -> Double {
        switch unit {
        case .minutes: hours * 60
        case .hours: hours
        case .days: hours / 24
        }
    }

    func label(_ plotted: Double, locale: Locale) -> String {
        Localizer(locale: locale).lifeTime(Decimal(plotted), unit: unit)
    }
}

extension FigureRenderer {
    func hours(_ money: Money, on day: FinancialDate) -> Double? {
        basis?.hours(ExactRational(money.amount), in: money.currency, on: day).flatMap(OverviewChartGeometry.number)
    }
}
