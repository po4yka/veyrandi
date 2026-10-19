#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// Synthetic asset positions in EUR with a total of 12979.00: Savings 67 percent, Everyday 17 percent,
    /// Global equity index fund 9 percent, and Other 7 percent (the whole percents add up to 100 by the largest
    /// remainder). The amounts are 8695.93, 2206.43, 1168.11, and 908.53. One row has no share, which draws a
    /// dashed empty track. The liabilities rows (Family loan 1500.00 and Credit card 420.00) have no track.
    private enum PositionRowPreviewFixture {
        struct Row: Identifiable {
            let name: String
            let amount: String
            let percent: String?
            var id: String { name }
        }

        static let assets = [
            Row(name: "Savings", amount: "8695.93", percent: "67"),
            Row(name: "Everyday", amount: "2206.43", percent: "17"),
            Row(name: "Global equity index fund", amount: "1168.11", percent: "9"),
            Row(name: "Other", amount: "908.53", percent: "7"),
        ]
        static let noShare = [Row(name: "Savings", amount: "8695.93", percent: nil)]
        static let liabilities = [
            Row(name: "Family loan", amount: "1500.00", percent: nil),
            Row(name: "Credit card", amount: "420.00", percent: nil),
        ]
    }

    private struct PositionRowPreviewHost: View {
        var body: some View {
            List {
                Section {
                    ForEach(PositionRowPreviewFixture.assets) { row in rowView(row, showsShare: true) }
                } header: {
                    Text(verbatim: "Assets")
                }
                Section {
                    ForEach(PositionRowPreviewFixture.noShare) { row in rowView(row, showsShare: true) }
                } header: {
                    Text(verbatim: "Share unavailable")
                }
                Section {
                    ForEach(PositionRowPreviewFixture.liabilities) { row in rowView(row, showsShare: false) }
                } header: {
                    Text(verbatim: "Liabilities")
                }
            }
        }

        private func rowView(_ row: PositionRowPreviewFixture.Row, showsShare: Bool) -> some View {
            NativePositionRow(
                name: row.name, amount: try? Money(row.amount, currency: .eur), isEstimated: false,
                showsShare: showsShare, percent: row.percent.flatMap { try? ExactDecimal($0) })
        }
    }

    #Preview("Asset rows with share tracks") {
        PositionRowPreviewHost()
    }

    #Preview("Amounts hidden") {
        PositionRowPreviewHost().environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        PositionRowPreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        PositionRowPreviewHost().environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 700)) {
        PositionRowPreviewHost()
    }
#endif
