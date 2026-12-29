public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeTransactionDay: Hashable, Sendable, Identifiable {
    public let date: FinancialDate
    public let records: [LedgerEvent]
    public let totals: NativeTransactionTotals
    public var id: FinancialDate { date }
}

public struct NativeTransactionResults: Hashable, Sendable {
    public let days: [NativeTransactionDay]
    public let plans: [NativeOccurrence]
    public let totals: NativeTransactionTotals
    public var count: Int { days.reduce(0) { $0 + $1.records.count } }

    package var hasSingleDayTotal: Bool {
        guard days.count == 1, let day = days.first, day.totals.life == nil, totals.lines.count == 1,
            day.totals.lines == totals.lines, let line = totals.lines.first
        else { return false }
        return line.income.isZero != line.expense.isZero
    }
}

public struct NativeRecordLinkGroups: Sendable {
    public let linked: [LedgerEvent]
    public let insideDates: [NativeTransactionDay]
    public let others: [NativeTransactionDay]
}

public struct NativeRecordLinkQuery: Sendable {
    public let query: NativeTransactionQuery
    public let linked: Set<UUID>
    public let dates: FinancialDateRange?

    public init(query: NativeTransactionQuery, linked: Set<UUID>, dates: FinancialDateRange?) {
        self.query = query
        self.linked = linked
        self.dates = dates
    }

    @concurrent
    public func search(
        book: LedgerBook, locale: Locale, hidden: Bool, today: FinancialDate, lifeTime: NativeTransactionTimeBasis?
    ) async -> NativeRecordLinkGroups? {
        do {
            let records = try query.results(in: book, locale: locale, amountsHidden: hidden, today: today)
            let rest = records.filter { !linked.contains($0.id.rawValue) }
            let inside = rest.filter { dates?.contains($0.dates.financialDate) == true }
            let others = rest.filter { dates?.contains($0.dates.financialDate) != true }
            return try .init(
                linked: records.filter { linked.contains($0.id.rawValue) },
                insideDates: NativeTransactionQuery.days(of: inside, category: nil, lifeTime: lifeTime),
                others: NativeTransactionQuery.days(of: others, category: nil, lifeTime: lifeTime))
        } catch {
            return nil
        }
    }
}

extension NativeTransactionQuery {
    public func investigate(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate,
        lifeTime: NativeTransactionTimeBasis? = nil
    ) throws -> NativeTransactionResults {
        let records = try results(in: book, locale: locale, amountsHidden: amountsHidden, today: today)
        return try .init(
            days: Self.days(of: records, category: category, lifeTime: lifeTime),
            plans: plans(in: book, locale: locale, amountsHidden: amountsHidden, today: today),
            totals: .init(records: records, category: category, everyCurrency: true))
    }

    public func days(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> [NativeTransactionDay] {
        try Self.days(
            of: results(in: book, locale: locale, amountsHidden: amountsHidden, today: today), category: category)
    }

    fileprivate static func days(
        of records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>?,
        lifeTime: NativeTransactionTimeBasis? = nil
    ) throws -> [NativeTransactionDay] {
        var result: [NativeTransactionDay] = []
        var current: [LedgerEvent] = []
        for event in records {
            if let last = current.last, last.dates.financialDate != event.dates.financialDate {
                try result.append(day(current, category: category, lifeTime: lifeTime))
                current = []
            }
            current.append(event)
        }
        if !current.isEmpty {
            try result.append(day(current, category: category, lifeTime: lifeTime))
        }
        return result
    }

    private static func day(
        _ records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>?,
        lifeTime: NativeTransactionTimeBasis?
    ) throws -> NativeTransactionDay {
        .init(
            date: records[0].dates.financialDate, records: records,
            totals: try .init(records: records, category: category, lifeTime: lifeTime))
    }

    public func plans(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> [NativeOccurrence] {
        let bounded = !amountsHidden && (minimumAmount != nil || maximumAmount != nil)
        guard state == .planned, tag == nil, payee == nil, !bounded, [nil, .expense, .income].contains(purpose)
        else { return [] }
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let numeric = isAmountText(term, in: book, locale: locale)
        if amountsHidden && numeric { return [] }
        let window = try FinancialDateRange(
            start: day ?? start ?? today.adding(days: -400), end: day ?? end ?? today.adding(days: 92))
        let categoryNames = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        return try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today).filter { row in
            guard row.isOpen, purpose.map({ row.direction.purpose == $0 }) ?? true,
                currency.map({ row.amount.currency == $0 }) ?? true,
                let terms = book.planning.repeatingPayments.first(where: { $0.payment.id == row.plan })?.currentTerms,
                account.map({ terms.account == $0 }) ?? true, category.map({ terms.category == $0 }) ?? true
            else { return false }
            if term.isEmpty { return true }
            if numeric { return matchesAmount(term, money: row.amount, locale: locale) }
            let fields = [row.name, terms.note ?? "", terms.category.flatMap { categoryNames[$0.id] } ?? ""]
            return fields.contains {
                $0.containsInSearch(term)
            }
        }
    }
}
