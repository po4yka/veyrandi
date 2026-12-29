import Foundation
import VeyrandiApplication
import VeyrandiCore

struct SurfaceSample {
    let hidden: Bool
    let currency: Currency
    let text: SystemSurfaceText
    let today: FinancialDate
    let last: Int
    let now: Date
    let calendar: Calendar

    static let scales: [String: Int] = [
        "DKK": 10, "NOK": 10, "SEK": 10, "PLN": 10, "CZK": 10, "MXN": 10, "TRY": 10, "UAH": 10, "EGP": 10,
        "CNY": 10, "HKD": 10, "TWD": 10, "THB": 10, "RUB": 100, "JPY": 100, "INR": 100, "KRW": 1_000,
        "IDR": 10_000, "VND": 10_000,
    ]

    static let space = UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()

    static func snapshot(
        on date: Date, localeIdentifier: String, hidden: Bool = false,
        locked: Bool = false
    ) -> SystemSurfaceSnapshot? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            let today = FinancialDate(checkedYear: year, month: month, day: day),
            let days = calendar.range(of: .day, in: .month, for: date)?.count
        else { return nil }
        let code = Locale(identifier: localeIdentifier).currency?.identifier ?? "USD"
        let sample = Self(
            hidden: hidden, currency: Currency(supportedCode: code) ?? .usd,
            text: SystemSurfaceText(localeIdentifier: localeIdentifier), today: today, last: days, now: date,
            calendar: calendar)
        guard let content = sample.content() else { return nil }
        return SystemSurfaceSnapshot(
            generatedAt: date, day: today, timeZoneID: TimeZone.current.identifier,
            localeIdentifier: localeIdentifier, amountsHidden: hidden, palette: .sage,
            state: locked ? .locked : .ready(content),
            lifeTime: SystemSurfaceLifeTime(
                days: 14_610, counted: today,
                total: sample.month.map { .init(unit: .hours, number: 46, period: $0, asOf: today) }))
    }

    func day(_ value: Int) -> FinancialDate? {
        FinancialDate(checkedYear: today.year, month: today.month, day: min(max(value, 1), last))
    }

    func later(_ offset: Int) -> FinancialDate? {
        guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { return nil }
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }

    var month: FinancialDateRange? { range(day(1), day(last)) }

    func range(_ start: FinancialDate?, _ end: FinancialDate?) -> FinancialDateRange? {
        guard let start, let end else { return nil }
        return FinancialDateRange(checkedStart: start, end: end)
    }

    var scale: Int { Self.scales[currency.code] ?? 1 }

    func scaled(_ amounts: [Double]) -> [Double] { hidden ? [] : amounts.map { $0 * Double(scale) } }

    func value(_ amount: Int) -> SystemSurfaceAmount? {
        guard !hidden, let money = Money(exactly: "\(amount * scale)", currency: currency) else { return nil }
        return SystemSurfaceAmount(money)
    }

    func content() -> SystemSurfaceContent? {
        guard let month, let horizon = later(14) else { return nil }
        return SystemSurfaceContent(
            spaceID: Self.space, spaceName: text("Personal"), reportingCurrency: currency.code,
            cashFlow: cashFlow(month), budgets: [budget(month)], accounts: accounts(),
            upcoming: SystemSurfaceUpcoming(horizonEnd: horizon, total: value(705), items: items()),
            netWorth: SystemSurfaceNetWorth(
                value: value(11_059), change: value(2_076), changeSince: later(-today.day),
                trend: scaled([8_420, 8_760, 8_983, 11_059])),
            trips: range(later(9), later(15)).map {
                [
                    SystemSurfaceTrip(
                        tripID: UUID(), name: text("Weekend trip"), dates: $0, currency: currency.code,
                        planned: value(900), spent: nil)
                ]
            } ?? [],
            subscriptions: SystemSurfaceSubscriptions(activeCount: 2, monthlyCost: value(35)))
    }

    func cashFlow(_ month: FinancialDateRange) -> SystemSurfaceCashFlow {
        let spans = [(1, 7, 827, true), (8, 14, 186, false), (15, 21, 228, true), (22, 28, 138, false)]
        var weeks: [SystemSurfaceCashFlow.Week] = spans.compactMap { span in
            let past = span.0 <= today.day
            return range(day(span.0), day(span.1)).map {
                .init(
                    dates: $0, expense: past ? value(span.2) : nil, hasIncome: !hidden && span.3 && past,
                    isCurrent: (span.0...span.1).contains(today.day))
            }
        }
        if last > 28, let rest = range(day(29), day(last)) {
            weeks.append(.init(dates: rest, expense: nil, hasIncome: false, isCurrent: today.day > 28))
        }
        let names: [(String.LocalizationValue, Int)] = [
            ("Housing", 753), ("Groceries", 243), ("Eating out", 168), ("Transport", 96),
        ]
        return SystemSurfaceCashFlow(
            period: month, difference: value(2_032), income: value(3_410), expense: value(1_378),
            weeks: weeks,
            categories: hidden ? [] : names.map { .init(categoryID: UUID(), name: text($0.0), amount: value($0.1)) })
    }

    func budget(_ month: FinancialDateRange) -> SystemSurfaceBudget {
        let spent = 318.0
        return SystemSurfaceBudget(
            budgetID: UUID(), name: text("Monthly"), period: month, daysLeft: last - today.day, limit: value(400),
            spent: value(318), remaining: value(82), isOver: hidden ? nil : false,
            cumulative: scaled((1...today.day).map { spent * Double($0) / Double(today.day) }),
            envelopes: envelopes(),
            evenPace: scaled((1...last).map { 400 * Double($0) / Double(last) }),
            paceShare: hidden ? nil : 0.8)
    }

    func envelopes() -> [SystemSurfaceBudget.Envelope] {
        let names: [(String.LocalizationValue, Int)] = [("Groceries", 7), ("Eating out", 20), ("Transport", 30)]
        return names.map { .init(id: UUID(), name: text($0.0), remaining: value($0.1), isOver: hidden ? nil : false) }
    }

    func accounts() -> SystemSurfaceAccounts {
        let names: [(String.LocalizationValue, Int)] = [("Everyday", 2_180), ("Savings", 8_695), ("Cash", 158)]
        let rows = names.map {
            SystemSurfaceAccounts.Row(
                unitID: UUID(), name: text($0.0), currency: currency.code, original: value($0.1),
                converted: value($0.1))
        }
        return SystemSurfaceAccounts(total: value(11_033), missingRates: 0, ratesDate: nil, rows: rows)
    }

    func items() -> [SystemSurfaceUpcoming.Item] {
        let plans: [(String.LocalizationValue, Int, Int)] = [
            ("Groceries", 2, 45), ("Music streaming", 4, 11), ("Rent", 6, 650),
        ]
        let icons = [2: "shopping-basket", 6: "house"]
        return plans.compactMap { plan in
            later(plan.1).map {
                .init(
                    id: "\(plan.1)", date: $0, title: text(plan.0), amount: value(plan.2), kind: .subscription,
                    eventID: nil, subscriptionID: UUID(), accountName: text("Everyday"), icon: icons[plan.1])
            }
        }
    }
}
