import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateLedgerOwner(_ operation: LedgerCommandOperation, at instant: Date) throws {
        switch operation {
        case .account(let value): try updateAccount(value, at: instant)
        case .unit(let value): try updateUnit(value, at: instant)
        case .opening(let value): try updateOpening(value, at: instant)
        case .event(let value): try updateEvent(value, at: instant)
        case .category(let value): try updateCategory(value, at: instant)
        case .counterparty(let value): try updateCounterparty(value, at: instant)
        default: throw DomainValidationError.invalidValue("ledger owner command")
        }
    }
}
