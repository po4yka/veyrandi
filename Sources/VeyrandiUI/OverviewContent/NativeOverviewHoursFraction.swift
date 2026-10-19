import Foundation
import VeyrandiCore

/// The fill of the hours bar of the work-time fact (DESIGN.md section 5, track and strip language): the hours
/// over the paid hours of the pay period. The value is geometry only; the hours figure comes from the exact
/// values.
enum NativeOverviewHoursFraction {
    /// The share of the paid hours that the purchase takes, in 0...1: a share above one fills the track, and a
    /// negative share fills nothing. `nil` when the share is unavailable (the net pay or the exchange rate is
    /// missing), which is a different state from the valid zero of a purchase that takes no hours.
    static func value(of share: ExactRational?) -> Double? {
        guard let share, let amount = try? share.quantized(using: .init(scale: 6)) else { return nil }
        return min(1, max(0, NSDecimalNumber(decimal: amount.value.decimalValue).doubleValue))
    }
}
