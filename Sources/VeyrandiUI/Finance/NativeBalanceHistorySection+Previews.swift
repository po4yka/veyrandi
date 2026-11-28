#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private enum BalanceHistoryPreviewFixture {
        static func day(_ month: Int, _ day: Int) -> FinancialDate? {
            FinancialDate(checkedYear: 2026, month: month, day: day)
        }

        static func history(start: (Int, Int), opening: String, changes: [(Int, Int, String)]) -> NativeBalanceHistory {
            guard var cursor = day(start.0, start.1), let last = day(9, 24),
                var balance = Money(exactly: opening, currency: .eur)
            else { return NativeBalanceHistory(points: []) }
            var points: [NativeBalanceHistoryPoint] = []
            while cursor <= last {
                for change in changes where change.0 == cursor.month && change.1 == cursor.day {
                    guard let amount = Money(exactly: change.2, currency: .eur) else {
                        preconditionFailure("balance history preview amount")
                    }
                    do {
                        balance = try balance.adding(amount)
                    } catch {
                        preconditionFailure("balance history preview sum: \(error)")
                    }
                }
                points.append(NativeBalanceHistoryPoint(day: cursor, balance: balance, isCurrent: cursor.month == 9))
                do {
                    cursor = try cursor.adding(days: 1)
                } catch {
                    preconditionFailure("balance history preview day: \(error)")
                }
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

    #Preview("iPad width", traits: .fixedLayout(width: 1194, height: 520)) {
        BalanceHistoryPreviewHost(history: BalanceHistoryPreviewFixture.month)
    }
#endif
