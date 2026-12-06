import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeChartTimeAxis: Hashable {
    let unit: NativeLifeTimeUnit

    init(largest hours: [Double]) {
        let size = hours.map(abs).max() ?? 0
        let exact = Self.decimal(size).flatMap { ExactDecimal(exactly: "\($0)") }.map { ExactRational($0) }
        unit = NativeLifeTimeValue.shown(exact)?.unit ?? .hours
    }

    func plotted(_ hours: Double) -> Double {
        switch unit {
        case .minutes: hours * 60
        case .hours: hours
        case .days: hours / 24
        }
    }

    func label(_ plotted: Double, locale: Locale) -> String {
        var value = Self.decimal(plotted) ?? .zero
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, unit == .minutes ? 0 : 1, .bankers)
        return Localizer(locale: locale).lifeTime(rounded, unit: unit)
    }

    func unitName(locale: Locale) -> String {
        let text = Localizer(locale: locale)
        switch unit {
        case .minutes: return text("Minutes")
        case .hours: return text("Hours")
        case .days: return text("Days")
        }
    }

    private static func decimal(_ value: Double) -> Decimal? {
        value.isFinite ? Decimal(string: String(value), locale: Locale(identifier: "en_US_POSIX")) : nil
    }
}

extension FigureRenderer {
    func hours(_ money: Money, on day: FinancialDate) -> Double? {
        basis?.hours(ExactRational(money.amount), in: money.currency, on: day).flatMap(OverviewChartGeometry.number)
    }
}
