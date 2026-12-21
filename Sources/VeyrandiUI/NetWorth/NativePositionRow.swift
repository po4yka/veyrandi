#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePositionRow: View {
        let name: String
        let amount: Money?
        let isEstimated: Bool
        var showsShare = false
        var percent: ExactDecimal?
        var caption: String?
        var time: (shown: String, spoken: String)?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        private var fraction: Double? {
            percent.map(NativeChartValue.fraction(percent:))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                        if let caption {
                            Text(verbatim: caption).font(Font.allo(.footnote)).foregroundStyle(
                                OverviewColors.secondaryLabel
                            )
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
                OverviewAmount(money: amount, estimated: isEstimated, time: time)
                if showsShare, !hidden, percent != nil {
                    Text(
                        verbatim: Localizer(locale: locale)(
                            "\(OverviewPresentation.percentage(percent, locale: locale, compact: true)) of assets")
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }
#endif
