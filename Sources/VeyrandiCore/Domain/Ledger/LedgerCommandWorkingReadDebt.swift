import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateDebt(_ value: DebtPlan, at instant: Date) throws {
        let old = debts.first { $0.debt.id == value.debt.id }
        // Financial settlement links are accepted only through their separate reviewed command.
        guard value.settlements == (old?.settlements ?? []) else {
            throw DomainValidationError.invalidState("debt settlements require reviewed acceptance")
        }
        if let old, !old.settlements.isEmpty {
            guard old.debt.definition.principal.currency == value.debt.definition.principal.currency else {
                throw DomainValidationError.invalidState("historical debt currency")
            }
        }
        let debt = try Debt(
            id: value.debt.id,
            metadata: rebasedMetadata(value.debt.metadata, previous: old?.debt.metadata, at: instant),
            definition: value.debt.definition)
        let updated = try DebtPlan(
            debt: debt, opened: value.opened, terms: value.terms, settlements: value.settlements,
            fees: value.fees, policy: value.policy)
        debts.upsert(updated, id: \.debt.id)
    }
}
