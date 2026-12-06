#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewUpcomingSummary: View {
        let items: [NativeOverviewUpcoming]
        var size: LumenMoneyText.Size = .row
        var scope: LocalizedStringKey?
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        private var totals: [Money]? {
            NativeOverviewProjection.upcomingTotalsIfAvailable(items)
        }

        private var lifeTime: (shown: String, spoken: String)? {
            guard let totals, let basis = figures.basis, let today = NativeFinancialDay.current(referenceDate)
            else { return nil }
            let parts = items.filter { $0.kind != .recorded }.compactMap { item in
                item.amount.map { (amount: $0, date: min(item.date, today)) }
            }
            return figures.text(
                FigureEntry(
                    hours: basis.total(parts)?.hours,
                    money: FigureEntry.sign(of: totals.map { ExactRational($0.amount) }),
                    as: .cost))
        }

        var body: some View {
            if items.contains(where: { $0.kind != .recorded }) {
                VStack(alignment: .leading, spacing: 4) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            Text.shell("Scheduled payments")
                            Spacer(minLength: 8)
                            if let scope { Text.shell(scope) }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Scheduled payments")
                            if let scope { Text.shell(scope) }
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(OverviewColors.secondaryLabel)
                    if let lifeTime {
                        LumenMoneyText(money: nil, size: size, estimated: true, time: lifeTime)
                    } else if let totals {
                        ForEach(Array(totals.enumerated()), id: \.offset) { _, amount in
                            LumenMoneyText(money: amount, size: size, estimated: true)
                        }
                    } else {
                        Text.shell("Unavailable")
                    }
                }
            }
        }
    }
#endif
