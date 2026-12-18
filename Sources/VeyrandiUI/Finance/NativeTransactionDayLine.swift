import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct NativeTransactionDayLine: Hashable, Sendable {
    struct Key: Hashable, Sendable {
        let query: NativeTransactionQuery
        let period: FinancialDateRange
        let spaceID: SpaceID
        let generation: Revision
        let locale: Locale
        let hidden: Bool
        let today: FinancialDate
        let currency: Currency
        let rates: [ExchangeRateBasis]
        let firstWeekday: Int

        func canBridge(to next: Self, saved: Bool) -> Bool {
            spaceID == next.spaceID && period == next.period && locale == next.locale && hidden == next.hidden
                && today == next.today && currency == next.currency && rates == next.rates
                && firstWeekday == next.firstWeekday
                && (generation == next.generation || (saved && query == next.query))
        }
    }

    struct Totals: Hashable, Sendable {
        let exactExpense: ExactQuantity
        let expense: Money
        let income: Money
        let expenseEstimated: Bool
        let incomeEstimated: Bool
    }

    static let dayLimit = 366

    let period: FinancialDateRange
    let line: LumenDayLine
    let categories: [EntityID<VeyrandiCore.Category>]
    private let spent: [ExactQuantity]
    private let income: [ExactQuantity]
    private let convertedExpenses: Set<Int>
    private let convertedIncome: Set<Int>

    static func period(query: NativeTransactionQuery, month: FinancialDateRange?) -> FinancialDateRange? {
        guard query.state == nil || query.state == .recorded else { return nil }
        let range: FinancialDateRange?
        switch (query.start, query.end) {
        case (nil, nil): range = month
        case (let start?, let end?): range = FinancialDateRange(checkedStart: start, end: end)
        default: range = nil
        }
        guard let range, range.start.days(to: range.end) < dayLimit else { return nil }
        return range
    }

    @concurrent
    static func load(_ key: Key, read: FinancialEngineRead) async -> NativeTransactionDayLine? {
        do {
            return try NativeTransactionDayLine(key, read: read)
        } catch {
            return nil
        }
    }

    private struct Sums {
        let currency: Currency
        var days: [LumenDayEntry]
        var spent: [ExactQuantity]
        var income: [ExactQuantity]
        var convertedExpenses: Set<Int> = []
        var convertedIncome: Set<Int> = []
        var categories: [EntityID<VeyrandiCore.Category>] = []

        init(count: Int, currency: Currency) {
            self.currency = currency
            days = Array(repeating: LumenDayEntry(), count: count)
            spent = Array(repeating: ExactQuantity(value: .zero, unit: .money(currency)), count: count)
            income = spent
        }

        mutating func record(_ day: Int) {
            if days.indices.contains(day) { days[day].records += 1 }
        }

        mutating func add(_ row: FinancialReportRow, day: Int) throws {
            guard days.indices.contains(day), row.income || row.expense || row.refund else { return }
            guard let value = row.value, let size = OverviewChartGeometry.value(value) else {
                days[day].complete = false
                return
            }
            if row.original.currency != currency {
                if row.income { convertedIncome.insert(day) }
                if row.expense || row.refund { convertedExpenses.insert(day) }
            }
            if row.income { income[day] = try income[day].adding(value) }
            guard row.expense || row.refund else { return }
            spent[day] = try row.expense ? spent[day].adding(value) : spent[day].subtracting(value)
            guard let category = row.category?.id else { return }
            let kind = categories.firstIndex(of: category) ?? categories.count
            if kind == categories.count { categories.append(category) }
            days[day].kinds[kind, default: 0] += row.expense ? size : -size
        }

        var entries: [LumenDayEntry] {
            days.indices.map { day in
                var entry = days[day]
                entry.spent = OverviewChartGeometry.value(spent[day]) ?? 0
                entry.income = OverviewChartGeometry.value(income[day]) ?? 0
                return entry
            }
        }
    }

    init?(_ key: Key, read: FinancialEngineRead) throws {
        let period = key.period
        var query = key.query
        query.day = nil
        query.start = period.start
        query.end = period.end
        let events = try query.results(
            in: read.ledger, locale: key.locale, amountsHidden: key.hidden, today: key.today)
        let report = try NativeFinancialReport.calculate(
            read: read, query: .init(period: period), cutoff: key.today, reportingCurrency: key.currency,
            rates: key.rates)
        guard let rows = report.value?.rows else { return nil }
        var sums = Sums(count: period.start.days(to: period.end) + 1, currency: key.currency)
        for event in events { sums.record(period.start.days(to: event.dates.financialDate)) }
        let shown = Set(events.map(\.id))
        for row in rows where shown.contains(row.event.id) {
            guard query.category == nil || row.category == query.category else { continue }
            try sums.add(row, day: period.start.days(to: row.date))
        }
        let monday = try FinancialDate(year: 1970, month: 1, day: 5)
        let weekday = (monday.days(to: period.start) % 7 + 7) % 7
        self.period = period
        line = LumenDayLine(
            entries: sums.entries, today: period.start.days(to: key.today),
            lead: (weekday - key.firstWeekday + 8) % 7)
        categories = sums.categories
        spent = sums.spent
        income = sums.income
        convertedExpenses = sums.convertedExpenses
        convertedIncome = sums.convertedIncome
    }

    func dates(of slot: Int) -> FinancialDateRange? {
        guard line.slots.indices.contains(slot) else { return nil }
        let days = line.slots[slot].days
        do {
            return try FinancialDateRange(
                start: period.start.adding(days: days.lowerBound), end: period.start.adding(days: days.upperBound - 1))
        } catch {
            return nil
        }
    }

    func slot(of day: FinancialDate?) -> Int? {
        guard let day, period.contains(day) else { return nil }
        return line.slot(containing: period.start.days(to: day))
    }

    func totals(of slot: Int) -> Totals? {
        guard line.slots.indices.contains(slot), line.slots[slot].complete else { return nil }
        let days = line.slots[slot].days.clamped(to: 0..<max(line.today + 1, 0))
        guard !days.isEmpty else { return nil }
        do {
            let expense = try spent[days].dropFirst().reduce(spent[days.lowerBound]) { try $0.adding($1) }
            let earned = try income[days].dropFirst().reduce(income[days.lowerBound]) { try $0.adding($1) }
            guard let out = expense.quantizedMoney, let into = earned.quantizedMoney else { return nil }
            return Totals(
                exactExpense: expense, expense: out.money, income: into.money,
                expenseEstimated: out.quantization.wasRounded || !convertedExpenses.isDisjoint(with: days),
                incomeEstimated: into.quantization.wasRounded || !convertedIncome.isDisjoint(with: days))
        } catch {
            return nil
        }
    }
}
