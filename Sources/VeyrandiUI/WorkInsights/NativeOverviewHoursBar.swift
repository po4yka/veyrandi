#if os(iOS)
    import Foundation
    import SwiftUI

    struct NativeOverviewHoursBar: View {
        let fraction: Double?
        let paidHours: String
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(spacing: 6) {
                LumenInsightSegments(fraction: fraction)
                if fraction != nil {
                    HStack(alignment: .firstTextBaseline) {
                        Text(0, format: .number.locale(locale))
                        Spacer()
                        Text.shell("Paid hours: \(paidHours)").multilineTextAlignment(.trailing)
                    }
                    .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.hoursBar")
        }
    }
#endif
