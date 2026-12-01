public import VeyrandiCore

public enum NativeEntryDuplicate {
    public static func match(_ draft: NativeEntryDraft, book: LedgerBook, arithmetic: Bool = false) -> LedgerEvent? {
        guard let source = draft.source, let unit = book.units.first(where: { $0.id == source.id }) else { return nil }
        let digits = (draft.foreignCurrency ?? unit.currency).minorUnits
        let parsed: ExactDecimal?
        if arithmetic {
            do {
                parsed = try NativeEntryArithmetic.evaluate(
                    draft.amountText, maximumFractionDigits: digits, localeIdentifier: draft.inputLocaleIdentifier)
            } catch {
                parsed = nil
            }
        } else {
            parsed = NativeLocalizedDecimalInput.value(
                draft.amountText, maximumFractionDigits: digits, localeIdentifier: draft.inputLocaleIdentifier)
        }
        guard let value = parsed, value.isPositive else { return nil }
        let amount = Money(value, currency: draft.foreignCurrency ?? unit.currency)
        let excluded = Set([draft.original?.id, draft.repeatedEvent?.id].compactMap { $0 })
        func same(_ component: EventComponent) -> Bool {
            guard component.purpose == draft.purpose, component.amount == amount else { return false }
            return draft.counterparty == nil || component.counterparty == draft.counterparty
        }
        func moved(_ movement: AccountMovement) -> Bool {
            movement.accountUnit.id == unit.id && (draft.kind != .transfer || movement.amount.isNegative)
        }
        return book.events.first { event in
            guard event.metadata.state.isActive, !excluded.contains(event.id), event.dates.financialDate == draft.date
            else { return false }
            return event.movements.contains(where: moved) && event.components.contains(where: same)
        }
    }
}
