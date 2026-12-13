public import VeyrandiCore

public struct NativeEntryReceipt: Sendable {
    public let event: LedgerEvent
    public let sourceAmount: Money
    public let credit: AccountMovement?
    public let fee: Money?
    public let source: ScopedReference<AccountUnit>

    public init?(_ draft: NativeEntryDraft, in book: LedgerBook) throws {
        guard let prepared = draft.prepared, book.spaceID == draft.spaceID,
            let record = book.receipt(for: draft.operationID), record.command == prepared.command,
            let event = record.command.operations.compactMap({ operation -> LedgerEvent? in
                if case .event(let value) = operation, value.id == draft.eventID { return value }
                return nil
            }).first,
            let movement = event.movements.first(where: { $0.id == draft.sourceMovementID })
        else { return nil }
        self.event = event
        source = movement.accountUnit
        credit = event.movements.first { $0.id == draft.destinationMovementID }
        fee = event.movements.first { $0.id == draft.feeMovementID }?.amount.negated()
        sourceAmount = try event.movements.filter { $0.accountUnit == movement.accountUnit }
            .reduce(Money(.zero, currency: movement.amount.currency)) { try $0.adding($1.amount) }
    }
}
