#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewUpcomingSummary: View {
        let items: [NativeOverviewUpcoming]
        var size: LumenMoneyText.Size = .row
        var scope: LocalizedStringKey?
        private var totals: [Money]? {
            do {
                return try NativeOverviewProjection.upcomingTotals(items)
            } catch {
                NativeFailureLog.record("overview upcoming totals", error)
                return nil
            }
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
                    if let totals {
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
