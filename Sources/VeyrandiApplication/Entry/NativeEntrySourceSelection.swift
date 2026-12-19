public import VeyrandiCore

extension NativeEntryDraft {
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
        if let foreignCurrency {
            result.source = reference; result.rateText = ""; result.receivedText = ""; result.feeText = ""
            result.foreignCurrency = foreignCurrency == unit.currency ? nil : foreignCurrency
            result.amountCurrency = foreignCurrency
            return result
        }
        let previous = amountCurrency ?? book.units.first { $0.id == source?.id }?.currency
        if let previous, previous != unit.currency {
            result.amountText = ""; result.receivedText = ""; result.feeText = ""; result.rateText = ""
        }
        result.source = reference; result.amountCurrency = unit.currency
        return result
    }

    public mutating func checkDestination(in book: LedgerBook) {
        guard prepared == nil, kind == .transfer else { return }
        let current = book.units.first {
            $0.id == destination?.id && destination?.spaceID == book.spaceID && $0.metadata.state.isActive
        }?.currency
        guard destinationCurrency != current || current == nil else { return }
        destinationCurrency = current
        receivedText = ""
        rateText = ""
    }

    public func selectingCurrency(_ currency: Currency, in book: LedgerBook) throws -> Self {
        guard spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        guard prepared == nil else { throw DomainValidationError.invalidState("resolve prepared entry first") }
        guard kind != .transfer else { throw DomainValidationError.invalidState("transfer currency") }
        guard let unit = book.units.first(where: { $0.id == source?.id }) else {
            throw DomainValidationError.missingReference("entry account")
        }
        var result = self
        if (foreignCurrency ?? unit.currency) != currency {
            result.rateText = ""; result.receivedText = ""; result.feeText = ""
        }
        result.foreignCurrency = currency == unit.currency ? nil : currency
        result.amountCurrency = currency
        return result
    }

    public func selectingKind(_ value: NativeEntryKind, in book: LedgerBook) throws -> Self {
        var result = self
        result.kind = value
        if value != .transfer { result.destinationCurrency = nil }
        guard value == .transfer, foreignCurrency != nil else { return result }
        result.foreignCurrency = nil; result.amountText = ""; result.rateText = ""
        result.amountCurrency = book.units.first { $0.id == source?.id }?.currency
        return result
    }
}

public enum NativeEntryStartAccount {
    public static func unit(in book: LedgerBook) -> AccountUnit? {
        let units = book.units.filter { unit in
            unit.metadata.state.isActive
                && book.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive }
        }
        if units.count == 1 { return units[0] }
        let usable = Set(units.map(\.id))
        let newest = book.eventRows.lazy
            .filter { $0.metadata.state.isActive }
            .filter { $0.content.movements.contains { usable.contains($0.accountUnit.id) } }
            .max { $0.dates.recordedAt < $1.dates.recordedAt }
        guard let unit = newest?.content.movements.first(where: { usable.contains($0.accountUnit.id) })?.accountUnit
        else { return nil }
        return units.first { $0.id == unit.id }
    }
}
