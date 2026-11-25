import Foundation
import VeyrandiCore

enum NativeOverviewHoursFraction {
    static func value(of share: ExactRational?) -> Double? {
        guard let share, let amount = try? share.quantized(using: .init(scale: 6)) else { return nil }
        return min(1, max(0, NSDecimalNumber(decimal: amount.value.decimalValue).doubleValue))
    }
}
