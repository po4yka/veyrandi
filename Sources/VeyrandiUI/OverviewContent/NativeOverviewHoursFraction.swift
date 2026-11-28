import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeOverviewHoursFraction {
    static func value(of share: ExactRational?) -> Double? {
        guard let share else { return nil }
        do {
            let amount = try share.quantized(using: .init(scale: 6))
            return min(1, max(0, NSDecimalNumber(decimal: amount.value.decimalValue).doubleValue))
        } catch {
            NativeFailureLog.record("overview hours fraction", error)
            return nil
        }
    }
}
