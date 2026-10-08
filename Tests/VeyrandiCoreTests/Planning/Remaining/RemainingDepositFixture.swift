import VeyrandiCore

struct RemainingDepositFixture {
    let plan: RemainingPlanFixture
    init() throws { plan = try RemainingPlanFixture() }
    func event(_ amount: String, purpose: ComponentPurpose, day: FinancialDate? = nil) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let part = try EventComponent(metadata: plan.finance.metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: plan.finance.metadata,
            component: .init(spaceID: plan.finance.metadata.spaceID, id: part.id), unit: plan.finance.unit,
            amount: Self.movementAmount(purpose, money))
        return try LedgerEvent(
            metadata: plan.finance.metadata, dates: .init(financialDate: day ?? plan.finance.day),
            content: .init(components: [part], movements: [movement]))
    }
    /// A retained deposit is cash-neutral: the exposure already took the money, so its movement is zero.
    private static func movementAmount(_ purpose: ComponentPurpose, _ money: Money) throws -> Money {
        switch purpose {
        case .depositReturn: money
        case .retainedDeposit: try Money("0", currency: money.currency)
        default: try money.negated()
        }
    }
    func ledger(_ events: [LedgerEvent]) throws -> LedgerBook {
        try LedgerBook(
            spaceID: plan.finance.metadata.spaceID, accounts: [plan.finance.account],
            units: [plan.finance.unit], openings: [plan.finance.opening], events: events)
    }
    func link(_ cost: CostComponent, actual: EventComponent, share: String) throws -> PlanActualLink {
        try PlanActualLink(
            metadata: plan.finance.metadata, cost: .init(spaceID: plan.finance.metadata.spaceID, id: cost.id),
            actual: .init(spaceID: plan.finance.metadata.spaceID, id: actual.id), share: Money(share, currency: .usd))
    }
    func exposure(_ link: PlanActualLink, returned: String = "0", disputed: String = "0") throws -> DepositExposure {
        try DepositExposure(
            metadata: plan.finance.metadata, cost: link.cost, payment: link.actual,
            amounts: .init(
                paid: link.share, returned: Money(returned, currency: .usd), retained: Money("0", currency: .usd),
                disputed: Money(disputed, currency: .usd)))
    }
    func settlement(
        _ exposure: DepositExposure, actual: EventComponent, share: String
    ) throws -> PlanDepositSettlement {
        try PlanDepositSettlement(
            metadata: plan.finance.metadata,
            basis: .init(
                exposure: .init(spaceID: plan.finance.metadata.spaceID, id: exposure.id),
                actual: .init(spaceID: plan.finance.metadata.spaceID, id: actual.id),
                share: Money(share, currency: .usd), kind: .returned))
    }
}
