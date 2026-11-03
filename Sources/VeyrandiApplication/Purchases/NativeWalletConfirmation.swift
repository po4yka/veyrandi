public import Foundation
public import VeyrandiCore

/// Turns a reviewed Wallet draft into an ordinary expense through the entry path (F-022). The account must hold the
/// currency of the payment; nothing is converted.
public enum NativeWalletConfirmation {
    public static func prepare(
        _ capture: NativeWalletCapture, unit: ScopedReference<AccountUnit>,
        category: ScopedReference<VeyrandiCore.Category>?, read: FinancialEngineRead,
        stamp: (deviceID: UUID, instant: Date)
    ) throws -> NativeEntryPrepared {
        guard capture.state == .pending, let day = capture.day else {
            throw DomainValidationError.invalidState("wallet capture")
        }
        let book = read.ledger
        var draft = NativeEntryDraft(spaceID: book.spaceID, date: day)
        draft.source = unit
        draft.category = category
        draft.amountCurrency = capture.amount.currency
        let merchant = capture.merchant.lowercased()
        let payee = book.catalog.counterparties.first { $0.metadata.state.isActive && $0.name.lowercased() == merchant }
        if let payee {
            draft.counterparty = .init(spaceID: book.spaceID, id: payee.id)
        } else {
            draft.note = capture.merchant
        }
        draft.ruleChoiceConfirmed = true
        return try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: capture.amount), read: read, deviceID: stamp.deviceID, instant: stamp.instant)
    }

    /// The account whose name or unit matches the card name of the payment, in its currency, when there is one.
    public static func suggestedUnit(for capture: NativeWalletCapture, book: LedgerBook) -> AccountUnit? {
        let units = book.units.filter { $0.metadata.state.isActive && $0.currency == capture.amount.currency }
        let card = capture.card.lowercased()
        let named = units.first { unit in
            book.accounts.first { $0.id == unit.account.id }?.name.lowercased() == card
        }
        if !card.isEmpty, let named {
            return named
        }
        return units.count == 1 ? units.first : nil
    }
}
