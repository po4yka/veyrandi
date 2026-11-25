public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// Income, expense and difference of original amounts, one line for each currency: a total never converts.
/// `ReportFlow` decides the side, so a refund lowers the expense, and a record left out of reports does not count.
public struct NativeTransactionTotals: Hashable, Sendable {
    public struct Line: Hashable, Sendable {
        public let income: Money
        public let expense: Money
        public let difference: Money

        public init(income: Money, expense: Money, difference: Money) {
            self.income = income
            self.expense = expense
            self.difference = difference
        }
    }

    public let lines: [Line]

    /// With a Category filter, a split record counts only its shares in that category, as the reports do
    /// (`ReportRowSelection`): the total of "Food" is not the whole receipt.
    public init(
        records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>? = nil, everyCurrency: Bool = false
    ) throws {
        var sides: [Currency: (income: ExactDecimal, expense: ExactDecimal)] = [:]
        for event in records where !event.content.annotations.excludedFromReports {
            for component in event.components {
                let flow = try ReportFlow.kind(component: component, movements: event.movements)
                if everyCurrency, category == nil, sides[component.amount.currency] == nil {
                    sides[component.amount.currency] = (.zero, .zero)
                }
                guard flow.income || flow.expense || flow.refund else { continue }
                var amount = component.amount.amount
                if let category {
                    let shares = event.content.classifications.filter {
                        $0.component.id == component.id && $0.category == category
                    }
                    guard !shares.isEmpty else { continue }
                    amount = try shares.reduce(ExactDecimal.zero) { try $0.adding($1.amount.amount) }
                }
                var side = sides[component.amount.currency] ?? (.zero, .zero)
                if flow.income { side.income = try side.income.adding(amount) }
                if flow.expense { side.expense = try side.expense.adding(amount) }
                if flow.refund { side.expense = try side.expense.subtracting(amount) }
                sides[component.amount.currency] = side
            }
        }
        lines = try sides.sorted { $0.key.code < $1.key.code }.map { currency, side in
            .init(
                income: Money(side.income, currency: currency), expense: Money(side.expense, currency: currency),
                difference: Money(try side.income.subtracting(side.expense), currency: currency))
        }
    }
}

/// The records of one financial day and their totals.
public struct NativeTransactionDay: Hashable, Sendable, Identifiable {
    public let date: FinancialDate
    public let records: [LedgerEvent]
    public let totals: NativeTransactionTotals
    public var id: FinancialDate { date }
}

/// What the Transactions root shows for one query.
public struct NativeTransactionResults: Hashable, Sendable {
    public let days: [NativeTransactionDay]
    public let plans: [NativeOccurrence]
    public let totals: NativeTransactionTotals
    public var count: Int { days.reduce(0) { $0 + $1.records.count } }
}

extension NativeTransactionQuery {
    public func investigate(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> NativeTransactionResults {
        let records = try results(in: book, locale: locale, amountsHidden: amountsHidden, today: today)
        return try .init(
            days: Self.days(of: records, category: category),
            plans: plans(in: book, locale: locale, amountsHidden: amountsHidden, today: today),
            totals: .init(records: records, category: category, everyCurrency: true))
    }

    public func days(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> [NativeTransactionDay] {
        try Self.days(
            of: results(in: book, locale: locale, amountsHidden: amountsHidden, today: today), category: category)
    }

    /// The records keep their result order, which is newest first.
    private static func days(
        of records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>?
    ) throws -> [NativeTransactionDay] {
        var result: [NativeTransactionDay] = []
        var current: [LedgerEvent] = []
        for event in records {
            if let last = current.last, last.dates.financialDate != event.dates.financialDate {
                try result.append(day(current, category: category))
                current = []
            }
            current.append(event)
        }
        if !current.isEmpty { try result.append(day(current, category: category)) }
        return result
    }

    private static func day(
        _ records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>?
    ) throws -> NativeTransactionDay {
        .init(
            date: records[0].dates.financialDate, records: records,
            totals: try .init(records: records, category: category))
    }

    /// The payments that still need a record, only under the Planned state: an overdue payment at any distance
    /// and the next three months, or the applied dates. A plan has no tag, payee or settled amount to match.
    public func plans(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> [NativeOccurrence] {
        let bounded = !amountsHidden && (minimumAmount != nil || maximumAmount != nil)
        guard state == .planned, tag == nil, payee == nil, !bounded, purpose == nil || purpose == .expense
        else { return [] }
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let numeric = isAmountText(term, in: book, locale: locale)
        if amountsHidden && numeric { return [] }
        let window = try FinancialDateRange(
            start: day ?? start ?? today.adding(days: -400), end: day ?? end ?? today.adding(days: 92))
        let categoryNames = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        return try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today).filter { row in
            guard row.isOpen, currency.map({ row.amount.currency == $0 }) ?? true,
                let terms = book.planning.repeatingPayments.first(where: { $0.payment.id == row.plan })?.currentTerms,
                account.map({ terms.account == $0 }) ?? true, category.map({ terms.category == $0 }) ?? true
            else { return false }
            if term.isEmpty { return true }
            if numeric { return matchesAmount(term, money: row.amount, locale: locale) }
            let fields = [row.name, terms.note ?? "", terms.category.flatMap { categoryNames[$0.id] } ?? ""]
            return fields.contains {
                $0.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
            }
        }
    }
}
