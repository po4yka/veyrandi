#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The share of the month (DESIGN.md section 5, owner decision of 2026-10-11): the planned average month of the
    /// subscriptions against the recorded spending and income of the month of today, each as a labeled row with a
    /// whole percent, the "Planned {part} of {base}" line, and a share track. A base that is zero or unavailable has no
    /// row.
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

        private var text: NativeSubscriptionCostText { .init(locale: locale) }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent {
                    Text(verbatim: text.percent(row)).monospacedDigit()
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
