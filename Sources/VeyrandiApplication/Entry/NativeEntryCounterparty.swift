import VeyrandiCore

enum NativeEntryCounterparty {
    static func requireAvailable(_ draft: NativeEntryDraft, in book: LedgerBook) throws {
        guard let reference = draft.counterparty else { return }
        try reference.require(spaceID: book.spaceID)
        let original = draft.original?.components.first { $0.purpose != .fee }?.counterparty
        guard let value = book.catalog.counterparties.first(where: { $0.id == reference.id }),
            value.metadata.state.isActive || (original == reference && value.metadata.state.hasFinancialEffect)
        else { throw DomainValidationError.invalidState("unavailable entry payee") }
    }
}
