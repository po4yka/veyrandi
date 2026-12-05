#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionMonthShareRows: View {
        let share: NativeSubscriptionMonthShare

        var body: some View {
            ForEach(share.rows) { row in
                NativeSubscriptionMonthShareRow(row: row, month: share.month)
            }
        }
    }

    private struct NativeSubscriptionMonthShareRow: View {
        let row: NativeSubscriptionMonthShare.Row
        let month: FinancialDate
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: NativeFinancialDay.current(referenceDate))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent {
                    Text(verbatim: text.percent(row)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: text.shareTitle(row, month: month))
                        Text(verbatim: text.shareDetail(row)).font(.caption).monospacedDigit()
                            .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
                NativeShareTrack(fraction: OverviewChartGeometry.value(ExactQuantity(value: row.ratio, unit: .scalar)))
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.subscriptionShare.\(row.base == .spending ? "spending" : "income")")
        }
    }
#endif
