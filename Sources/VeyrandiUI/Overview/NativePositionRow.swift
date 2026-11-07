#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    /// A row of the Assets or Liabilities detail: the name and the amount. An asset row also shows the 4 pt
    /// share-of-assets track under its name and the whole percent as text (DESIGN.md section 5, track and strip
    /// language). The track is decorative and the percent text carries the share; the percent and the amount
    /// hide with hidden amounts, and the track stays empty. A missing share draws a dashed empty track. At an
    /// accessibility text size the name and the amount stack.
    struct NativePositionRow: View {
        let name: String
        let amount: Money?
        let isEstimated: Bool
        var showsShare = false
        /// The whole percent of the asset total, from the largest remainder; `nil` when the shares are unavailable.
        var percent: ExactDecimal?
        /// A secondary line under the name, such as the next debt payment.
        var caption: String?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        private var fraction: Double? {
            percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                        if let caption {
                            Text(verbatim: caption).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    values
                }
                if showsShare {
                    NativeShareTrack(fraction: fraction, height: 4)
                }
            }
            .accessibilityElement(children: .combine)
        }

        private var layout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }

        private var values: some View {
            VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                OverviewAmount(money: amount, estimated: isEstimated)
                if showsShare, !hidden, percent != nil {
                    Text(
                        verbatim: Localizer(locale: locale)(
                            "\(OverviewPresentation.percentage(percent, locale: locale, compact: true)) of assets")
                    )
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }
#endif
