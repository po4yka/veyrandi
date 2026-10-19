#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic EUR balance histories; today is 24 September 2026. The month series is the account of the spec:
    /// EUR 2000.00 opened on 1 September and an expense of 50.00 on 10 September, so the 24 daily points are
    /// 2000.00 from the 1st to the 9th and 1950.00 from the 10th to the 24th (opening 2000.00 on 1 September,
    /// lowest 1950.00 on 10 September, latest 1950.00 on 24 September). The two-month series opens on 20 August
    /// with 3200.00, falls by 800.00 on 5 September to 2400.00 (lowest), and rises by 500.00 on 18 September to
    /// 2900.00 (latest), so August draws neutral and September tinted. The overdrawn series opens on 1 September
    /// with 300.00 and falls by 420.00 on 8 September to -120.00, so the plot crosses zero. The narrow series
    /// opens on 1 September with 100.00 and falls by 8.00 on 10 September to 92.00, so the gridlines step by 2.5
    /// and every label keeps two decimals. Opened today keeps one point of 2000.00.
    private enum BalanceHistoryPreviewFixture {
        static func day(_ month: Int, _ day: Int) -> FinancialDate? {
            try? FinancialDate(year: 2026, month: month, day: day)
        }

        /// Daily points from `start` to 24 September. The balance starts at `opening` and each change applies
        /// from its own day; the days of September are the current period.
        static func history(start: (Int, Int), opening: String, changes: [(Int, Int, String)]) -> NativeBalanceHistory {
            guard var cursor = day(start.0, start.1), let last = day(9, 24),
                var balance = try? Money(opening, currency: .eur)
            else { return NativeBalanceHistory(points: []) }
            var points: [NativeBalanceHistoryPoint] = []
            while cursor <= last {
                for change in changes where change.0 == cursor.month && change.1 == cursor.day {
                    if let amount = try? Money(change.2, currency: .eur), let next = try? balance.adding(amount) {
                        balance = next
                    }
                }
                points.append(NativeBalanceHistoryPoint(day: cursor, balance: balance, isCurrent: cursor.month == 9))
                guard let next = try? cursor.adding(days: 1) else { break }
                cursor = next
            }
            return NativeBalanceHistory(points: points)
        }

        static var month: NativeBalanceHistory {
            history(start: (9, 1), opening: "2000.00", changes: [(9, 10, "-50.00")])
        }

        static var twoMonths: NativeBalanceHistory {
            history(start: (8, 20), opening: "3200.00", changes: [(9, 5, "-800.00"), (9, 18, "500.00")])
        }

        static var overdrawn: NativeBalanceHistory {
            history(start: (9, 1), opening: "300.00", changes: [(9, 8, "-420.00")])
        }

        static var narrowRange: NativeBalanceHistory {
            history(start: (9, 1), opening: "100.00", changes: [(9, 10, "-8.00")])
        }

        static var openedToday: NativeBalanceHistory {
            history(start: (9, 24), opening: "2000.00", changes: [])
        }
    }

    /// The section in the list of the account detail. The plot is built with the locale of the environment, as
    /// the account detail builds it; a `nil` history is the Unavailable state.
    private struct BalanceHistoryPreviewHost: View {
        let history: NativeBalanceHistory?
        @Environment(\.locale) private var locale

        var body: some View {
            List { NativeBalanceHistorySection(load: load) }
        }

        private var load: NativeBalanceHistoryLoad {
            guard let history else { return .unavailable }
            return .loaded(history, NativeBalanceHistoryPlot.make(history, locale: locale))
        }
    }

    #Preview("One month") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.month)
    }

    #Preview("Neutral August and tinted September") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.twoMonths)
    }

    #Preview("Crosses zero") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.overdrawn)
    }

    #Preview("Narrow range") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.narrowRange)
    }

    #Preview("Opened today") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.openedToday)
    }

    #Preview("Unavailable") {
        BalanceHistoryPreviewHost(history: nil)
    }

    #Preview("Amounts hidden") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.twoMonths)
            .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.twoMonths)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.twoMonths)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    /// The section shows from a page width of 1100 pt, so the iPad preview is a landscape 11-inch width.
    #Preview("iPad width", traits: .fixedLayout(width: 1194, height: 520)) {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.month)
    }
#endif
