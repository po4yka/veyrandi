import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeOverviewHoursFraction {
    static func value(of share: ExactRational?) -> Double? {
        guard let share, let amount = share.quantizedIfRepresentable(scale: 6) else { return nil }
        return NativeChartValue.unit(amount.value.decimalValue)
    }
}
