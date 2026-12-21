#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionMonthShareRows: View {
        let share: NativeSubscriptionMonthShare
        let today: FinancialDate?

        var body: some View {
            ForEach(share.rows) { row in
                NativeSubscriptionMonthShareRow(row: row, month: share.month, today: today)
            }
        }
    }

    private struct NativeSubscriptionMonthShareRow: View {
        let row: NativeSubscriptionMonthShare.Row
        let month: FinancialDate
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: today)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent {
                    Text(verbatim: text.percent(row)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: text.shareTitle(row, month: month))
                        Text(verbatim: text.shareDetail(row)).font(Font.allo(.footnote)).monospacedDigit()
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
