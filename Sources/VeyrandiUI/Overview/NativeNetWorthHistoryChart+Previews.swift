#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic net worth history in EUR; today is 24 September 2026. The main series is the month ends of March
    /// to August and today: 6950.00, 7480.00, 7990.00, 8420.00, 8760.00, 8983.22, and 11059.00. The change of
    /// each snapshot is unavailable for March, which has no earlier snapshot in the list, and 530.00, 510.00,
    /// 430.00, 340.00, 223.22, and 2075.78 after it, so the change over All is 4109.00 and over the recent range
    /// (June to today) 2639.00. The missing-June series has no June value, so July has no change and the change
    /// over All is unavailable. The negative series is 1200.00, 640.00, 90.00, -420.00, -150.00, -790.00, and
    /// 300.00, so the plot crosses zero. Two snapshots keep only August and today; one keeps only today.
    private enum NetWorthHistoryPreviewFixture {
        static let dates: [FinancialDate] = [(3, 31), (4, 30), (5, 31), (6, 30), (7, 31), (8, 31), (9, 24)]
            .compactMap { day($0.0, $0.1) }

        static func day(_ month: Int, _ day: Int) -> FinancialDate? {
            try? FinancialDate(year: 2026, month: month, day: day)
        }

        static func money(_ amount: String?) -> Money? {
            amount.flatMap { try? Money($0, currency: .eur) }
        }

        /// Rows from the amounts and the changes, in date order. A `nil` amount is an incomplete snapshot.
        static func history(amounts: [String?], changes: [String?]) -> NativeNetWorthHistory {
            NativeNetWorthHistory(
                rows: dates.indices.map { index in
                    NativeNetWorthHistory.Row(
                        date: dates[index], netWorth: money(amounts[index]), change: money(changes[index]),
                        isEstimated: false, isCurrent: index == dates.count - 1)
                })
        }

        static let changes: [String?] = [nil, "530.00", "510.00", "430.00", "340.00", "223.22", "2075.78"]

        static var seven: NativeNetWorthHistory {
            history(
                amounts: ["6950.00", "7480.00", "7990.00", "8420.00", "8760.00", "8983.22", "11059.00"],
                changes: changes)
        }

        static var missingJune: NativeNetWorthHistory {
            history(
                amounts: ["6950.00", "7480.00", "7990.00", nil, "8760.00", "8983.22", "11059.00"],
                changes: [nil, "530.00", "510.00", nil, nil, "223.22", "2075.78"])
        }

        static var negative: NativeNetWorthHistory {
            history(
                amounts: ["1200.00", "640.00", "90.00", "-420.00", "-150.00", "-790.00", "300.00"],
                changes: [nil, "-560.00", "-550.00", "-510.00", "270.00", "-640.00", "1090.00"])
        }

        static var two: NativeNetWorthHistory {
            history(
                amounts: [nil, nil, nil, nil, nil, "8983.22", "11059.00"],
                changes: [nil, nil, nil, nil, nil, nil, "2075.78"])
        }

        static var one: NativeNetWorthHistory {
            history(amounts: [nil, nil, nil, nil, nil, nil, "11059.00"], changes: [nil, nil, nil, nil, nil, nil, nil])
        }

        static var none: NativeNetWorthHistory {
            history(amounts: [nil, nil, nil, nil, nil, nil, nil], changes: [nil, nil, nil, nil, nil, nil, nil])
        }
    }

    /// The chart in a list row, as the Net worth detail shows it.
    private struct NetWorthHistoryPreviewHost: View {
        let history: NativeNetWorthHistory
        let initialRange: NativeNetWorthHistory.Range
        @State private var selection: FinancialDate?

        init(
            history: NativeNetWorthHistory, initialRange: NativeNetWorthHistory.Range = .all,
            selected: FinancialDate? = nil
        ) {
            self.history = history
            self.initialRange = initialRange
            _selection = State(initialValue: selected)
        }

        var body: some View {
            List {
                Section {
                    NativeNetWorthHistoryChart(
                        history: history, currency: .eur, selection: $selection, initialRange: initialRange,
                        showList: {}, showSnapshot: { _ in })
                }
            }
        }
    }

    #Preview("Seven points, All") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.seven)
    }

    #Preview("Mark selected") {
        NetWorthHistoryPreviewHost(
            history: NetWorthHistoryPreviewFixture.seven, selected: NetWorthHistoryPreviewFixture.day(8, 31))
    }

    #Preview("Recent range") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.seven, initialRange: .recent)
    }

    #Preview("Missing June breaks the line") {
        NetWorthHistoryPreviewHost(
            history: NetWorthHistoryPreviewFixture.missingJune, selected: NetWorthHistoryPreviewFixture.day(7, 31))
    }

    #Preview("Negative snapshots cross zero") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.negative)
    }

    #Preview("Two snapshots") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.two)
    }

    #Preview("One snapshot") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.one)
    }

    #Preview("No snapshot") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.none)
    }

    #Preview("Amounts hidden") {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.seven).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        NetWorthHistoryPreviewHost(
            history: NetWorthHistoryPreviewFixture.seven, selected: NetWorthHistoryPreviewFixture.day(8, 31)
        )
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        NetWorthHistoryPreviewHost(
            history: NetWorthHistoryPreviewFixture.seven, selected: NetWorthHistoryPreviewFixture.day(8, 31)
        )
        .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 520)) {
        NetWorthHistoryPreviewHost(history: NetWorthHistoryPreviewFixture.seven)
    }
#endif
