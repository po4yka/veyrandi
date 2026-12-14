#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum BalanceHistoryPreviewFixture {
        static func day(_ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: 2026, month: month, day: day)
        }

        static func history(
            start: (Int, Int), opening: String, changes: [(Int, Int, String)]
        ) throws -> NativeBalanceHistory {
            var cursor = try day(start.0, start.1)
            let last = try day(9, 24)
            var balance = try Money(opening, currency: .eur)
            var points: [NativeBalanceHistoryPoint] = []
            while cursor <= last {
                for change in changes where change.0 == cursor.month && change.1 == cursor.day {
                    balance = try balance.adding(Money(change.2, currency: .eur))
                }
                points.append(NativeBalanceHistoryPoint(day: cursor, balance: balance, isCurrent: cursor.month == 9))
                cursor = try cursor.adding(days: 1)
            }
            return NativeBalanceHistory(points: points)
        }

        static var month: NativeBalanceHistory {
            get throws { try history(start: (9, 1), opening: "2000.00", changes: [(9, 10, "-50.00")]) }
        }

        static var twoMonths: NativeBalanceHistory {
            get throws {
                try history(start: (8, 20), opening: "3200.00", changes: [(9, 5, "-800.00"), (9, 18, "500.00")])
            }
        }

        static var overdrawn: NativeBalanceHistory {
            get throws { try history(start: (9, 1), opening: "300.00", changes: [(9, 8, "-420.00")]) }
        }

        static var narrowRange: NativeBalanceHistory {
            get throws { try history(start: (9, 1), opening: "100.00", changes: [(9, 10, "-8.00")]) }
        }

        static var openedToday: NativeBalanceHistory {
            get throws { try history(start: (9, 24), opening: "2000.00", changes: []) }
        }
    }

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
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.month
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }

    #Preview("Neutral August and tinted September") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.twoMonths
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }

    #Preview("Crosses zero") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.overdrawn
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }

    #Preview("Narrow range") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.narrowRange
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }

    #Preview("Opened today") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.openedToday
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }

    #Preview("Unavailable") {
        BalanceHistoryPreviewHost(history: nil)
    }

    #Preview("Amounts hidden") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.twoMonths
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
        .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.twoMonths
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.twoMonths
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
        .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 1194, height: 520)) {
        NativePreviewFixture {
            try BalanceHistoryPreviewFixture.month
        } content: {
            BalanceHistoryPreviewHost(history: $0)
        }
    }
#endif
