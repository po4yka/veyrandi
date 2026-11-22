#if DEBUG
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import WidgetKit

    /// Synthetic previews of the example fixture (24 September 2026). They read no stored data.
    struct SurfacePreviewFixture {
        let hidden: Bool

        static let space = UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()

        static func day(_ month: Int, _ day: Int) -> FinancialDate? {
            try? FinancialDate(year: 2026, month: month, day: day)
        }

        static func range(_ start: FinancialDate?, _ end: FinancialDate?) -> FinancialDateRange? {
            guard let start, let end else { return nil }
            return try? FinancialDateRange(start: start, end: end)
        }

        static func entry(
            hidden: Bool = false, locked: Bool = false, output: SystemSurfaceLockScreenOutput = .generic
        ) -> SurfaceEntry {
            let fixture = Self(hidden: hidden)
            let snapshot = day(9, 24).flatMap { today in
                fixture.content().map {
                    SystemSurfaceSnapshot(
                        generatedAt: Date(timeIntervalSince1970: 1_790_230_000), day: today,
                        timeZoneID: "Europe/Berlin", localeIdentifier: "en_US", amountsHidden: hidden,
                        lockScreenOutput: output, palette: .sage, state: locked ? .locked : .ready($0))
                }
            }
            return SurfaceEntry(
                date: Date(timeIntervalSince1970: 1_790_231_000), previewSnapshot: snapshot, isPlaceholder: false)
        }

        func value(_ text: String, _ estimated: Bool = false) -> SystemSurfaceAmount? {
            guard !hidden, let money = try? Money(text, currency: .eur) else { return nil }
            return SystemSurfaceAmount(money, isEstimated: estimated)
        }

        func content() -> SystemSurfaceContent? {
            guard let month = Self.range(Self.day(9, 1), Self.day(9, 30)), let horizon = Self.day(10, 7) else {
                return nil
            }
            return SystemSurfaceContent(
                spaceID: Self.space, spaceName: "Personal", reportingCurrency: "EUR", cashFlow: cashFlow(month),
                budgets: [budget(month)], accounts: accounts(),
                upcoming: SystemSurfaceUpcoming(horizonEnd: horizon, total: value("705.99"), items: items()),
                netWorth: SystemSurfaceNetWorth(
                    value: value("11059.00", true), change: value("2075.78", true), changeSince: Self.day(8, 31),
                    trend: hidden ? [] : [8420, 8760, 8983.22, 11059]),
                trips: Self.range(Self.day(10, 3), Self.day(10, 9)).map {
                    [
                        SystemSurfaceTrip(
                            tripID: UUID(), name: "Tbilisi trip", dates: $0, currency: "EUR",
                            planned: value("900.00"), spent: nil)
                    ]
                } ?? [],
                subscriptions: SystemSurfaceSubscriptions(activeCount: 2, monthlyCost: value("34.89")))
        }

        func cashFlow(_ month: FinancialDateRange) -> SystemSurfaceCashFlow {
            let spans = [
                (1, 6, "826.65", true), (7, 13, "185.62", false), (14, 20, "227.98", true), (21, 27, "137.97", false),
            ]
            var weeks: [SystemSurfaceCashFlow.Week] = spans.compactMap { span in
                Self.range(Self.day(9, span.0), Self.day(9, span.1)).map {
                    .init(dates: $0, expense: value(span.2), hasIncome: !hidden && span.3, isCurrent: span.0 == 21)
                }
            }
            if let last = Self.range(Self.day(9, 28), Self.day(9, 30)) {
                weeks.append(.init(dates: last, expense: nil, hasIncome: false, isCurrent: false))
            }
            let names = [
                ("Housing", "752.50"), ("Groceries", "243.10"), ("Eating out", "168.40"), ("Transport", "96.22"),
            ]
            return SystemSurfaceCashFlow(
                period: month, difference: value("2031.78", true), income: value("3410.00"),
                expense: value("1378.22", true), weeks: weeks,
                categories: hidden ? [] : names.map { .init(categoryID: UUID(), name: $0.0, amount: value($0.1)) })
        }

        func budget(_ month: FinancialDateRange) -> SystemSurfaceBudget {
            SystemSurfaceBudget(
                budgetID: UUID(), name: "Monthly", period: month, daysLeft: 6, limit: value("400.00"),
                spent: value("507.72"), remaining: value("-107.72"), isOver: hidden ? nil : true,
                cumulative: hidden ? [] : (1...24).map { 507.72 * Double($0) / 24 },
                envelopes: [
                    ("Groceries", "6.90", false), ("Eating out", "-48.40", true), ("Transport", "30.00", false),
                ]
                .map {
                    .init(id: UUID(), name: $0.0, remaining: value($0.1), isOver: hidden ? nil : $0.2)
                },
                evenPace: hidden ? [] : (1...30).map { 400 * Double($0) / 30 }, paceShare: hidden ? nil : 0.8)
        }

        func accounts() -> SystemSurfaceAccounts {
            let rows = [("Everyday", "2180.00"), ("Savings", "8695.00"), ("Cash", "157.50")].map {
                SystemSurfaceAccounts.Row(
                    unitID: UUID(), name: $0.0, currency: "EUR", original: value($0.1), converted: value($0.1))
            }
            return SystemSurfaceAccounts(total: value("11032.50"), missingRates: 0, ratesDate: nil, rows: rows)
        }

        func items() -> [SystemSurfaceUpcoming.Item] {
            let plans = [("Weekly groceries", 26, "45.00"), ("Music streaming", 28, "10.99"), ("Rent", 30, "650.00")]
            return plans.compactMap(item)
        }

        private func item(_ plan: (String, Int, String)) -> SystemSurfaceUpcoming.Item? {
            Self.day(9, plan.1).map {
                .init(
                    id: plan.0, date: $0, title: plan.0, amount: value(plan.2), kind: .subscription, eventID: nil,
                    subscriptionID: UUID(), accountName: "Everyday")
            }
        }
    }

    extension SurfacePreviewFixture {
        static var shown: SurfaceEntry { entry() }
        static var hiddenEntry: SurfaceEntry { entry(hidden: true) }
        static var named: SurfaceEntry { entry(output: .namesAndAmounts) }
        static var lockedEntry: SurfaceEntry { entry(locked: true) }
    }

    private typealias Fixture = SurfacePreviewFixture

    #Preview("Cash flow S", as: .systemSmall) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow M", as: .systemMedium) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow L", as: .systemLarge) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow L hidden", as: .systemLarge) { CashFlowWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Accounts M hidden", as: .systemMedium) { AccountsWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Budget S", as: .systemSmall) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget M hidden", as: .systemMedium) { BudgetWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Budget L", as: .systemLarge) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget inline generic", as: .accessoryInline) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget rectangle named", as: .accessoryRectangular) { BudgetWidget() } timeline: { Fixture.named }
    #Preview("Accounts M", as: .systemMedium) { AccountsWidget() } timeline: { Fixture.shown }
    #Preview("Upcoming L", as: .systemLarge) { UpcomingWidget() } timeline: { Fixture.shown }
    #Preview("Upcoming rectangle", as: .accessoryRectangular) { UpcomingWidget() } timeline: { Fixture.shown }
    #Preview("Net worth M", as: .systemMedium) { NetWorthWidget() } timeline: { Fixture.shown }
    #Preview("Trip M", as: .systemMedium) { TripWidget() } timeline: { Fixture.shown }
    #Preview("Locked S", as: .systemSmall) { BudgetWidget() } timeline: { Fixture.lockedEntry }
#endif
