#if os(iOS)
    import Foundation
    import SwiftUI

    /// The hours bar of the work-time fact (DESIGN.md section 5, track and strip language, and section 7): the
    /// hours over the paid hours of the pay period as an ink fill on a neutral track, with the end labels 0 and the
    /// paid hours. A missing fraction (the net pay or the exchange rate is missing) draws the dashed empty track of
    /// a missing value, hidden amounts draw the plain empty track, and both show no labels. The bar is decorative;
    /// the hours figure and the share line carry the values.
    struct NativeOverviewHoursBar: View {
        /// The hours over the paid hours, in 0...1; `nil` when the hours are unavailable or hidden.
        let fraction: Double?
        let paidHours: String
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(spacing: 4) {
                NativeShareTrack(fraction: fraction)
                if fraction != nil {
                    HStack(alignment: .firstTextBaseline) {
                        Text(0, format: .number.locale(locale))
                        Spacer()
                        Text.shell("Paid hours: \(paidHours)").multilineTextAlignment(.trailing)
                    }
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.hoursBar")
        }
    }
#endif
