#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct LumenPeriodAxis: View {
        let period: FinancialDateRange
        let fraction: Double?
        @Environment(\.locale) private var locale

        var body: some View {
            LumenPeriodAxisLayout(fraction: fraction ?? 1) {
                date(period.start).opacity(fraction ?? 1 >= 0.3 ? 1 : 0)
                Text.shell("Today").foregroundStyle(Color.primary).opacity(fraction == nil ? 0 : 1)
                date(period.end).opacity(fraction ?? 0 <= 0.7 ? 1 : 0)
            }
            .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            .accessibilityHidden(true)
        }

        private func date(_ day: FinancialDate) -> Text {
            guard let date = NativeFinancialDay.display(day) else { return Text(verbatim: "") }
            return Text(date, format: .dateTime.day().month().shown(in: locale))
        }
    }

    private struct LumenPeriodAxisLayout: Layout {
        let fraction: Double

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            return CGSize(width: proposal.width ?? 0, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard subviews.count == 3 else { return }
            let today = subviews[1].sizeThatFits(.unspecified).width
            let place = bounds.minX + bounds.width * fraction - today / 2
            let free = max(bounds.maxX - today, bounds.minX)
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: .unspecified)
            subviews[1].place(
                at: CGPoint(x: min(max(place, bounds.minX), free), y: bounds.minY), anchor: .topLeading,
                proposal: .unspecified)
            subviews[2].place(
                at: CGPoint(x: bounds.maxX, y: bounds.minY), anchor: .topTrailing, proposal: .unspecified)
        }
    }
#endif
