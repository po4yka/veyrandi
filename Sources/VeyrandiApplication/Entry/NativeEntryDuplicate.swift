public import VeyrandiCore

/// A saved record that looks like the draft: the same day, account, type and amount, and the same payee when the
/// draft names one. The form shows a hint and still saves; the record it edits or repeats is not a duplicate.
public enum NativeEntryDuplicate {
    public static func match(_ draft: NativeEntryDraft, book: LedgerBook) -> LedgerEvent? {
        guard draft.kind != .transfer, let source = draft.source,
            let unit = book.units.first(where: { $0.id == source.id }),
            let value = try? NativeLocalizedDecimalInput.parse(
                draft.amountText, maximumFractionDigits: (draft.foreignCurrency ?? unit.currency).minorUnits,
                localeIdentifier: draft.inputLocaleIdentifier),
            value.isPositive
        else { return nil }
        // The typed digits are in the chosen currency, as the record keeps them.
        let amount = Money(value, currency: draft.foreignCurrency ?? unit.currency)
        let excluded = Set([draft.original?.id, draft.repeatedEvent?.id].compactMap { $0 })
        func same(_ component: EventComponent) -> Bool {
            guard component.purpose == draft.kind.purpose, component.amount == amount else { return false }
            return draft.counterparty == nil || component.counterparty == draft.counterparty
        }
        return book.events.first { event in
            guard event.metadata.state.isActive, !excluded.contains(event.id), event.dates.financialDate == draft.date
            else { return false }
            return event.movements.contains { $0.accountUnit.id == unit.id } && event.components.contains(where: same)
        }
    }
}
