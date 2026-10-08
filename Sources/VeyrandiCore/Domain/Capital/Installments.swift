public struct InstallmentAgreement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "InstallmentAgreement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let purchase: ScopedReference<EventComponent>
    public let purchaseCost: Money
    public let principalObligations: [ScopedReference<Obligation>]

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, purchase: ScopedReference<EventComponent>,
        purchaseCost: Money, principalObligations: [ScopedReference<Obligation>]
    ) throws {
        try purchase.require(spaceID: metadata.spaceID)
        try purchaseCost.requirePositive()
        try PlanningValidation.unique(principalObligations)
        for reference in principalObligations { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.purchase = purchase
        self.purchaseCost = purchaseCost
        self.principalObligations = principalObligations
    }

    public func validatePrincipal(_ obligations: [Obligation]) throws {
        try PlanningValidation.unique(obligations.map(\.id))
        let selected = obligations.filter {
            principalObligations.contains(ScopedReference(spaceID: $0.metadata.spaceID, id: $0.id))
        }
        guard selected.count == principalObligations.count else {
            throw DomainValidationError.missingReference("installment principal")
        }
        for obligation in selected {
            try obligation.metadata.require(spaceID: metadata.spaceID)
            guard obligation.terms.direction == .payable, obligation.metadata.state.hasFinancialEffect else {
                throw DomainValidationError.invalidValue("installment principal obligation")
            }
            guard obligation.terms.owner == .installment(ScopedReference(spaceID: metadata.spaceID, id: id)) else {
                throw DomainValidationError.invalidValue("installment principal owner")
            }
        }
        let sum = try PlanningValidation.total(selected.map(\.terms.due), currency: purchaseCost.currency)
        guard sum == purchaseCost else { throw DomainValidationError.invalidValue("installment principal total") }
    }
}
