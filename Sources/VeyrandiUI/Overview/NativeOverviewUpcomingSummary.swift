#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewUpcomingSummary: View {
        let items: [NativeOverviewUpcoming]
        let today: FinancialDate?
        var size: LumenMoneyText.Size = .row
        var scope: LocalizedStringKey?
        @Figures private var figures
        private var totals: [Money]? {
            NativeOverviewProjection.upcomingTotalsIfAvailable(items)
        }

        private var lifeTime: (shown: String, spoken: String)? {
            guard let totals, let today else { return nil }
            let parts = items.filter(\.isScheduledPayment).compactMap { item in
                item.amount.map { (amount: $0, date: min(item.date, today)) }
            }
            let money = FigureEntry.sign(of: totals.map { ExactRational($0.amount) })
            return figures.block({ basis in
                FigureBlock(entries: [
                    FigureEntry(hours: basis.total(parts), money: money, as: .cost, estimated: true)
                ])
            })?.first?.text
        }

        var body: some View {
            if items.contains(where: \.isScheduledPayment) {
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
                    .font(Font.allo(.footnote))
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
