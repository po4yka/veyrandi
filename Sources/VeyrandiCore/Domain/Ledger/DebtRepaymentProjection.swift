import Foundation

public struct DebtRepaymentProjection: Hashable, Sendable {
    public let before: DebtPosition
    public let after: DebtPosition
    public let balances: [LedgerUnitBalance]
    public let requiresOverpaymentConfirmation: Bool

}

extension LedgerBook {
    public func repaymentProjection(for review: ReviewedDebtSettlement) throws -> DebtRepaymentProjection {
        guard review.basis.spaceID == spaceID, review.basis.storeGeneration == generation,
            capital.debts.contains(review.source), review.source.debt.metadata.state == .active,
            event(id: review.event.id) == nil,
            !capital.debts.flatMap(\.settlements).contains(where: {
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
            guard let unit = units.first(where: { $0.id == movement.accountUnit.id }),
                unit.metadata.state == .active,
                accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state == .active })
            else { throw DomainValidationError.invalidState("debt repayment account unavailable") }
        }
        let next = try DebtPlan(
            debt: review.source.debt, opened: review.source.opened, terms: review.source.terms,
            settlements: review.source.settlements + [review.settlement], fees: review.source.fees,
            policy: review.source.policy, repayment: review.source.repayment, payoff: review.source.payoff)
        let candidate = try LedgerBook(
            spaceID: spaceID, generation: generation, accounts: accounts, units: units,
            openings: openings, events: events + [review.event], reconciliations: reconciliations,
            catalog: catalog,
            planning: planning,
            capital: .init(
                debts: capital.debts.map { $0.debt.id == next.debt.id ? next : $0 },
                assets: capital.assets, holdings: capital.holdings, noncash: capital.noncash,
                snapshots: capital.snapshots),
            execution: execution)
        let context = try FinancialCalculationContext(
            basis: review.basis, cutoff: review.cutoff, reportingCurrency: next.debt.definition.principal.currency)
        let before = try DebtEngine.evaluate(
            review.source.calculation(events: events), context: context, currentBasis: review.basis)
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
