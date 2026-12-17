public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeEntrySession {
    public func repeatRecent(_ operation: NativeEntryRecentOperation, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved, let book = ledger.book else { return }
        busy = true
        defer { busy = false }
        do {
            var value = try repeatedDraft(operation, book: book, date: date, locale: locale)
            inputMode = .fullForm
            defaultSelection = .unassigned
            if await loadDefaults(), let defaults {
                defaultSelection = defaults.selection(in: book)
                switch defaultSelection {
                case .available(let unit):
                    value.source =
                        unit.currency == operation.source.currency && unit.id != value.destination?.id
                        ? .init(spaceID: book.spaceID, id: unit.id) : nil
                case .unavailable: value.source = nil
                case .unassigned: break
                }
            }
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }

    public var editConflict: LedgerEvent? {
        guard !saved, !submitting, let original = draft?.original,
            let current = ledger.book?.event(id: original.id), current != original
        else { return nil }
        return current
    }

    public func keepMine(amounts: NativeEntryAmounts?) async {
        guard !busy, let current = editConflict, current.metadata.state.isActive, current.isEditableInEntryForm else {
            return
        }
        if draft?.prepared != nil {
            await reviewAgain()
            guard !saved, draft?.prepared == nil else { return }
        }
        guard var value = draft else { return }
        value.original = current
        draft = value
        failure = nil
        await save(amounts: amounts)
    }

    public func beginEdit(_ event: LedgerEvent, locale: Locale) async {
        guard !busy, let book = ledger.book, draft == nil || saved else { return }
        do {
            var value = try NativeEntryDraft.editing(event, book: book, inputLocaleIdentifier: locale.identifier)
            func amountText(_ money: Money) -> String { LocalizedMoneyInput.text(money, locale: locale) }
            if let principal = event.components.first(where: { $0.purpose != .fee }) {
                value.amountText = amountText(principal.amount)
            }
            if value.kind == .transfer,
                let received = event.movements.first(where: {
                    $0.component.id == value.componentID && $0.amount.isPositive
                })
            {
                value.receivedText = amountText(received.amount)
            }
            if let fee = event.components.first(where: { $0.purpose == .fee }) {
                value.feeText = amountText(fee.amount)
            }
            value.rateText = value.rateText.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
            inputMode = .fullForm
            await beginCleanDraft(value)
        } catch { failure = .changedSource }
    }

}

extension NativeEntrySession {
    public func startTemplate(_ template: EntryTemplate, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved else { return }
        busy = true
        defer { busy = false }
        do {
            guard await loadDefaults(), let book = ledger.book else { return }
            let value = try NativeTemplateUse.draft(template, in: book, date: date, locale: locale, defaults: defaults)
            defaultSelection = defaults?.selection(in: book) ?? .unassigned
            inputMode = defaults?.mode == .amountFirst ? .amountFirst : .fullForm
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }
}

extension NativeEntrySession {
    public func duplicate(_ event: LedgerEvent, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved, let book = ledger.book else { return }
        busy = true
        defer { busy = false }
        do {
            let operation = try NativeEntryRecentOperation(event: event, book: book)
            let value = try repeatedDraft(operation, book: book, date: date, locale: locale)
            inputMode = .fullForm; defaultSelection = .unassigned
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }

    package func repeatedDraft(
        _ operation: NativeEntryRecentOperation, book: LedgerBook, date: FinancialDate, locale: Locale
    ) throws -> NativeEntryDraft {
        var value = try NativeEntryDraft.repeating(
            operation, book: book, date: date, inputLocaleIdentifier: locale.identifier)
        func amountText(_ money: Money) -> String { LocalizedMoneyInput.text(money, locale: locale) }
        value.amountText = amountText(operation.amount)
        value.receivedText = operation.received.map(amountText) ?? ""
        value.feeText = operation.fee.map(amountText) ?? ""
        value.rateText = value.rateText.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        return value
    }
}
