public import Foundation
import Synchronization
public import VeyrandiCore

/// The investigation context is separate from the accepted ledger and survives detail navigation.
public struct NativeTransactionQuery: Hashable, Sendable {
    public var text = ""
    public var account: ScopedReference<AccountUnit>?
    public var purpose: ComponentPurpose?
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var currency: Currency?
    public var start: FinancialDate?
    public var end: FinancialDate?
    public var tag: ScopedReference<Tag>?
    public var payee: ScopedReference<Counterparty>?
    /// The bounds are original amounts of one currency. A record in another currency never matches: no conversion.
    public var minimumAmount: Money?
    public var maximumAmount: Money?
    public var state: State?
    /// The one calendar day of a Transactions result.
    public var day: FinancialDate?

    public init() {}

    public enum State: String, CaseIterable, Hashable, Sendable {
        case recorded, future, draft, planned
    }

    /// One filter that the person applied, in the order of its token. Search text is not a filter.
    public enum Filter: String, Hashable, Sendable, Identifiable {
        case account, purpose, category, currency, tag, payee, date, amount, state, day
        public var id: String { rawValue }
    }

    public func appliedFilters(amountsHidden: Bool) -> [Filter] {
        let bounded = !amountsHidden && (minimumAmount != nil || maximumAmount != nil)
        let filters: [(Filter, Bool)] = [
            (.account, account != nil), (.purpose, purpose != nil), (.category, category != nil),
            (.currency, currency != nil), (.tag, tag != nil), (.payee, payee != nil),
            (.date, start != nil || end != nil), (.amount, bounded), (.state, state != nil), (.day, day != nil),
        ]
        return filters.filter(\.1).map(\.0)
    }

    public mutating func remove(_ filter: Filter) {
        switch filter {
        case .account: account = nil
        case .purpose: purpose = nil
        case .category: category = nil
        case .currency: currency = nil
        case .tag: tag = nil
        case .payee: payee = nil
        case .date: start = nil; end = nil
        case .amount: minimumAmount = nil; maximumAmount = nil
        case .state: state = nil
        case .day: day = nil
        }
    }

    public var isAmountLookup: Bool { Self.isAmountText(text) }

    /// The query of the record list: the month is its date range while Search is off and no date or day filter
    /// is set. Search, a date filter, and the planned and draft lists keep every date.
    public func scoped(to month: FinancialDateRange?, searching: Bool) -> NativeTransactionQuery {
        guard let month, !searching, start == nil, end == nil, day == nil, state != .planned, state != .draft else {
            return self
        }
        var query = self
        query.start = month.start
        query.end = month.end
        return query
    }

    public func results(
        in book: LedgerBook, locale: Locale, amountsHidden: Bool, today: FinancialDate
    ) throws -> [LedgerEvent] {
        try Task.checkCancellation()
        try validate(in: book)
        if state == .draft || state == .planned { return [] }
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let numeric = isAmountText(term, in: book, locale: locale)
        // Hidden mode cannot disclose amounts through the result set or result count.
        if amountsHidden && numeric { return [] }
        let accountNames = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0.name) })
        let unitNames = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, accountNames[$0.account.id] ?? "") })
        let categoryNames = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        let payeeNames = Dictionary(uniqueKeysWithValues: book.catalog.counterparties.map { ($0.id, $0.name) })
        let tagNames = Dictionary(uniqueKeysWithValues: book.catalog.tags.map { ($0.id, $0.name) })
        return try book.events.filter { event in
            try Task.checkCancellation()
            guard event.metadata.state.isActive, matchesDate(event.dates.financialDate, today: today),
                tag.map({ reference in event.content.tagLinks.contains { $0.tag == reference } }) ?? true
            else { return false }
            return event.components.contains { component in
                guard matches(component, of: event, amountsHidden: amountsHidden) else { return false }
                if term.isEmpty { return true }
                let movements = event.movements.filter { $0.component.id == component.id }
                if numeric {
                    return ([component.amount] + movements.map(\.amount)).contains {
                        matchesAmount(term, money: $0, locale: locale)
                    }
                }
                let splits = event.content.classifications.filter { $0.component.id == component.id }
                let fields =
                    [event.content.note ?? "", component.counterparty.flatMap { payeeNames[$0.id] } ?? ""]
                    + movements.compactMap { unitNames[$0.accountUnit.id] }
                    + splits.compactMap { $0.category.flatMap { categoryNames[$0.id] } }
                    + event.content.tagLinks.compactMap { tagNames[$0.tag.id] }
                return fields.contains {
                    $0.range(of: term, options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
                }
            }
        }.sorted {
            if $0.dates.financialDate != $1.dates.financialDate {
                return $0.dates.financialDate > $1.dates.financialDate
            }
            if $0.dates.recordedAt != $1.dates.recordedAt { return $0.dates.recordedAt > $1.dates.recordedAt }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
    }

    private func validate(in book: LedgerBook) throws {
        try account?.require(spaceID: book.spaceID)
        try category?.require(spaceID: book.spaceID)
        try tag?.require(spaceID: book.spaceID)
        try payee?.require(spaceID: book.spaceID)
        try validateDates()
        try validateAmounts()
    }

    private func matches(_ component: EventComponent, of event: LedgerEvent, amountsHidden: Bool) -> Bool {
        let movements = event.movements.filter { $0.component.id == component.id }
        let splits = event.content.classifications.filter { $0.component.id == component.id }
        let originals = [component.amount] + movements.map(\.amount)
        return (purpose.map { component.purpose == $0 } ?? true)
            && (payee.map { component.counterparty == $0 } ?? true)
            && (account.map { ref in movements.contains { $0.accountUnit == ref } } ?? true)
            && (category.map { ref in splits.contains { $0.category == ref } } ?? true)
            && (currency.map { code in originals.contains { $0.currency == code } } ?? true)
            && (amountsHidden || matchesBounds(originals))
    }

    private func matchesDate(_ date: FinancialDate, today: FinancialDate) -> Bool {
        guard start.map({ date >= $0 }) ?? true, end.map({ date <= $0 }) ?? true, day.map({ date == $0 }) ?? true
        else { return false }
        switch state {
        case .recorded: return date <= today
        case .future: return date > today
        case .draft, .planned, nil: return true
        }
    }

    private func matchesBounds(_ originals: [Money]) -> Bool {
        guard let currency = minimumAmount?.currency ?? maximumAmount?.currency else { return true }
        return originals.contains { money in
            guard money.currency == currency, let size = money.isNegative ? try? money.negated() : money
            else { return false }
            return (minimumAmount.map { size.amount >= $0.amount } ?? true)
                && (maximumAmount.map { size.amount <= $0.amount } ?? true)
        }
    }

    func matchesAmount(_ term: String, money: Money, locale: Locale) -> Bool {
        let value = Self.strippingMarkers(
            [money.currency.code, Self.currencySymbol(money.currency, locale: locale)], from: term)
        guard let parsed = try? LocalizedMoneyInput.parse(value, currency: money.currency, locale: locale) else {
            return false
        }
        // Unsigned lookup finds either original side; a signed lookup preserves the movement direction.
        if parsed == money { return true }
        return parsed.isPositive && money.isNegative && (try? money.negated()) == parsed
    }

    private static let symbols = Mutex<[String: String]>([:])

    /// The currency symbol of the locale, made once: a search checks every part of every record on each key press.
    static func currencySymbol(_ currency: Currency, locale: Locale) -> String {
        let key = locale.identifier + "|" + currency.code
        if let known = symbols.withLock({ $0[key] }) { return known }
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.code
        let symbol = formatter.currencySymbol ?? ""
        symbols.withLock { $0[key] = symbol }
        return symbol
    }

    /// Removes a currency code or symbol at either end, in any letter case, as the person can type it.
    static func strippingMarkers(_ markers: [String], from text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for marker in markers where !marker.isEmpty {
            if let range = value.range(of: marker, options: [.anchored, .caseInsensitive]) {
                value.removeSubrange(range)
            }
            if let range = value.range(of: marker, options: [.anchored, .backwards, .caseInsensitive]) {
                value.removeSubrange(range)
            }
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return value
    }

    /// `symbols` are the currency symbols of the book in the locale: a symbol with letters, such as "kr", is not
    /// search text.
    static func isAmountText(_ text: String, symbols: [String] = []) -> Bool {
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.contains(where: { $0.isNumber }) else { return false }
        let value = strippingMarkers(Currency.supportedCodes + symbols, from: term)
        return !value.unicodeScalars.contains { CharacterSet.letters.contains($0) }
    }

    func isAmountText(_ text: String, in book: LedgerBook, locale: Locale) -> Bool {
        Self.isAmountText(
            text, symbols: Set(book.units.map(\.currency)).map { Self.currencySymbol($0, locale: locale) })
    }

    private func validateDates() throws {
        if let start, let end, start > end { throw DomainValidationError.invalidValue("transaction date range") }
    }

    private func validateAmounts() throws {
        guard let minimumAmount, let maximumAmount else { return }
        if minimumAmount.currency != maximumAmount.currency || minimumAmount.amount > maximumAmount.amount {
            throw DomainValidationError.invalidValue("transaction amount range")
        }
    }
}

extension NativeTransactionQuery {
    @concurrent
    func search(
        book: LedgerBook, locale: Locale, hidden: Bool, today: FinancialDate
    ) async -> NativeTransactionResults? {
        try? investigate(in: book, locale: locale, amountsHidden: hidden, today: today)
    }

    func firstRecord(in results: NativeTransactionResults?) -> EntityID<LedgerEvent>? {
        switch state {
        case .planned, .draft: nil
        case .recorded, .future, nil: results?.days.first?.records.first?.id
        }
    }
}
