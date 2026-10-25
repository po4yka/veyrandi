public import VeyrandiCore

extension NativeEntryDraft {
    /// An explicit account choice carries currency; incompatible monetary input is cleared, never converted.
    public func selectingSource(_ reference: ScopedReference<AccountUnit>?, in book: LedgerBook) throws -> Self {
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        guard prepared == nil else { throw DomainValidationError.invalidState("resolve prepared entry first") }
        try reference?.require(spaceID: book.spaceID)
        var result = self
        guard let reference else { result.source = nil; return result }
        guard let unit = book.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
            book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else {
            throw DomainValidationError.invalidState("unavailable entry account")
        }
        let previous = amountCurrency ?? book.units.first { $0.id == source?.id }?.currency
        if let previous, previous != unit.currency {
            result.amountText = ""; result.receivedText = ""; result.feeText = ""; result.rateText = ""
        }
        result.source = reference; result.amountCurrency = unit.currency
        return result
    }
}
