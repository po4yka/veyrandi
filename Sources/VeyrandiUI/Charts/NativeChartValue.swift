import Foundation
import VeyrandiCore

enum NativeChartValue {
    static func plotted(_ value: Decimal) -> Double { NSDecimalNumber(decimal: value).doubleValue }

    static func plotted(_ value: ExactDecimal) -> Double { plotted(value.decimalValue) }

    static func plotted(_ money: Money) -> Double { plotted(money.amount) }

    static func fraction(percent: ExactDecimal) -> Double { plotted(percent) / 100 }

    static func unit(_ share: Decimal) -> Double { min(1, max(0, plotted(share))) }
}
