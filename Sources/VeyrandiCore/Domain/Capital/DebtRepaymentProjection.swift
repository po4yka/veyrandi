import Foundation

/// Exact review facts calculated from one accepted ledger generation and the proposed actual.
public struct DebtRepaymentProjection: Hashable, Sendable {
    public let before: DebtPosition
    public let after: DebtPosition
    public let balances: [LedgerUnitBalance]
    public let requiresOverpaymentConfirmation: Bool

    public static func evaluate(_ review: ReviewedDebtSettlement, in book: LedgerBook) throws -> Self {
        guard review.basis.spaceID == book.spaceID, review.basis.storeGeneration == book.generation,
            book.capital.debts.contains(review.source), review.source.debt.metadata.state == .active,
            !book.events.contains(where: { $0.id == review.event.id }),
            !book.capital.debts.flatMap(\.settlements).contains(where: {
                $0.settlement.id == review.settlement.settlement.id
            })
        else { throw DomainValidationError.conflict }
        guard review.event.metadata.state == .active, review.settlement.settlement.metadata.state == .active,
            !review.event.isBilateralSide, !review.event.movements.isEmpty
        else { throw DomainValidationError.invalidValue("debt repayment actual") }
        let actualParts = try DebtCalculationValidation.actualParts(review.settlement)
        guard Set(actualParts.map { $0.component.id }) == Set(review.event.components.map(\.id)) else {
            throw DomainValidationError.invalidValue("debt repayment unrelated components")
        }
        for movement in review.event.movements {
            guard let unit = book.units.first(where: { $0.id == movement.accountUnit.id }),
                unit.metadata.state == .active,
                book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state == .active })
            else { throw DomainValidationError.invalidState("debt repayment account unavailable") }
        }
        let next = try DebtPlan(
            debt: review.source.debt, opened: review.source.opened, terms: review.source.terms,
            settlements: review.source.settlements + [review.settlement], fees: review.source.fees,
            policy: review.source.policy, repayment: review.source.repayment, payoff: review.source.payoff)
        let candidate = try LedgerBook(
            spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: book.events + [review.event], catalog: book.catalog,
            planning: book.planning,
            capital: .init(
                debts: book.capital.debts.map { $0.debt.id == next.debt.id ? next : $0 },
                assets: book.capital.assets, holdings: book.capital.holdings, noncash: book.capital.noncash,
                snapshots: book.capital.snapshots),
            execution: book.execution)
        let context = try FinancialCalculationContext(
            basis: review.basis, cutoff: review.cutoff, reportingCurrency: next.debt.definition.principal.currency)
        let before = try DebtEngine.evaluate(
            review.source.calculation(events: book.events), context: context, currentBasis: review.basis)
        let after = try DebtEngine.evaluate(
            next.calculation(events: candidate.events), context: context, currentBasis: review.basis)
        guard let first = before.value, let last = after.value else {
            throw DomainValidationError.invalidState("debt repayment calculation unavailable")
        }
        return .init(
            before: first, after: last, balances: try candidate.balances(asOf: review.cutoff),
            requiresOverpaymentConfirmation: try last.overpayment.value.compared(to: first.overpayment.value)
                == .orderedDescending)
    }
}
