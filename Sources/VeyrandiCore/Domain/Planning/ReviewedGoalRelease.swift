public import Foundation

/// A reviewed release of goal money: a withdrawal of part of one assignment, or the reversal of a whole assignment
/// with its reason. The cash stays in its account; only the reservation for the goal ends.
public struct ReviewedGoalRelease: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let goal: ScopedReference<SavingsGoal>
    public let use: FundingUse
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency, goal: ScopedReference<SavingsGoal>,
        use: FundingUse, timeZoneIdentifier: String
    ) throws {
        try goal.require(spaceID: basis.spaceID)
        try use.metadata.require(spaceID: basis.spaceID)
        try use.money.require(currency: currency)
        guard case .released = use.kind else { throw DomainValidationError.invalidValue("goal release kind") }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.basis = basis; self.cutoff = cutoff; self.currency = currency; self.goal = goal; self.use = use
        self.timeZoneIdentifier = zone.identifier
    }

    func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        guard today == cutoff else { throw DomainValidationError.invalidState("goal release review date changed") }
    }
}

extension LedgerBook {
    /// The released assignment is an active assignment of the active goal, in the goal currency.
    func requireGoalRelease(_ review: ReviewedGoalRelease) throws {
        guard let goal = planning.goals.first(where: { $0.id == review.goal.id }), goal.metadata.state.isActive,
            let target = planning.targets.first(where: { $0.id == goal.target.id }), target.metadata.state.isActive,
            target.definition.purpose == .goal,
            let allocation = planning.allocations.first(where: { $0.id == review.use.allocation.id }),
            allocation.metadata.state.isActive, allocation.target == goal.target
        else { throw DomainValidationError.conflict }
        try review.use.money.require(currency: allocation.assignment.money.currency)
    }
}
