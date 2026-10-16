#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewUpcomingSummary: View {
        let items: [NativeOverviewUpcoming]
        private var totals: [Money]? {
            try? NativeOverviewProjection.upcomingTotals(items)
        }

        var body: some View {
            if items.contains(where: { $0.kind == .subscription }) {
                LazyVStack(alignment: .leading, spacing: 4) {
                    Text.shell("Scheduled payments").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    if let totals {
                        ForEach(Array(totals.enumerated()), id: \.offset) { _, amount in
                            OverviewAmount(money: amount, estimated: true)
                        }
                    } else {
                        Text.shell("Unavailable")
                    }
                }
            }
        }
    }
#endif
