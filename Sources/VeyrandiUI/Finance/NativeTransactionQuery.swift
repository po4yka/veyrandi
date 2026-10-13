public import Foundation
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

    public init() {}

    public var isAmountLookup: Bool { isAmountQuery(text.trimmingCharacters(in: .whitespacesAndNewlines)) }

    public func results(in book: LedgerBook, locale: Locale, amountsHidden: Bool) throws -> [LedgerEvent] {
        try account?.require(spaceID: book.spaceID)
        try category?.require(spaceID: book.spaceID)
        try validateDates()
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let numeric = isAmountQuery(term)
        // Hidden mode cannot disclose amounts through the result set or result count.
        if amountsHidden && numeric { return [] }
        let accountNames = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0.name) })
        let unitNames = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, accountNames[$0.account.id] ?? "") })
        let categoryNames = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        let payeeNames = Dictionary(uniqueKeysWithValues: book.catalog.counterparties.map { ($0.id, $0.name) })
        return book.events.filter { event in
            guard event.metadata.state.isActive,
                start.map({ event.dates.financialDate >= $0 }) ?? true,
                end.map({ event.dates.financialDate <= $0 }) ?? true
            else { return false }
            return event.components.contains { component in
                guard purpose.map({ component.purpose == $0 }) ?? true else { return false }
                let movements = event.movements.filter { $0.component.id == component.id }
                guard account.map({ ref in movements.contains { $0.accountUnit == ref } }) ?? true else { return false }
                let splits = event.content.classifications.filter { $0.component.id == component.id }
                guard category.map({ ref in splits.contains { $0.category == ref } }) ?? true else { return false }
                let originals = [component.amount] + movements.map(\.amount)
                guard currency.map({ code in originals.contains { $0.currency == code } }) ?? true else { return false }
                if term.isEmpty { return true }
                if numeric { return originals.contains { matchesAmount(term, money: $0, locale: locale) } }
                let fields =
                    [event.content.note ?? "", component.counterparty.flatMap { payeeNames[$0.id] } ?? ""]
                    + movements.compactMap { unitNames[$0.accountUnit.id] }
                    + splits.compactMap { $0.category.flatMap { categoryNames[$0.id] } }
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

    private func matchesAmount(_ term: String, money: Money, locale: Locale) -> Bool {
        var value = term
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = money.currency.code
        for marker in [money.currency.code, formatter.currencySymbol ?? ""] where !marker.isEmpty {
            if value.hasPrefix(marker) { value.removeFirst(marker.count) }
            if value.hasSuffix(marker) { value.removeLast(marker.count) }
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let parsed = try? LocalizedMoneyInput.parse(value, currency: money.currency, locale: locale) else {
            return false
        }
        // Unsigned lookup finds either original side; a signed lookup preserves the movement direction.
        if parsed == money { return true }
        return parsed.isPositive && money.isNegative && (try? money.negated()) == parsed
    }

    private func isAmountQuery(_ term: String) -> Bool {
        guard term.contains(where: { $0.isNumber }) else { return false }
        var value = term.uppercased()
        for code in Currency.supportedCodes {
            if value.hasPrefix(code) { value.removeFirst(code.count) }
            if value.hasSuffix(code) { value.removeLast(code.count) }
        }
        return !value.unicodeScalars.contains { CharacterSet.letters.contains($0) }
    }

    private func validateDates() throws {
        if let start, let end, start > end { throw DomainValidationError.invalidValue("transaction date range") }
    }
}
