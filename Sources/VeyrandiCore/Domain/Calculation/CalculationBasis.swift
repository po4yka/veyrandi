public enum CalculationDateEligibility: Hashable, Sendable {
    case asOf
    case forecastHorizon
}

public struct CalculationBasis: Hashable, Sendable {
    public let query: CalculationQuery
    public let readBasis: CalculationReadBasis
    public let inputs: [ResolvedCalculationInput]
    public let gaps: Set<CalculationGap>
    public let dateEligibility: CalculationDateEligibility

    public init(
        query: CalculationQuery, readBasis: CalculationReadBasis, inputs: [ResolvedCalculationInput],
        dateEligibility: CalculationDateEligibility = .asOf
    ) throws {
        try PlanningValidation.unique(inputs.map(\.record.reference))
        try CalculationDateValidation.requirePolicy(query: query, eligibility: dateEligibility)
        try CalculationDependencies.requireMembership(query: query, inputs: inputs)
        for selected in query.selection { try selected.require(spaceID: readBasis.spaceID) }
        for input in inputs {
            try input.metadata.require(spaceID: readBasis.spaceID)
            guard input.readBasis == readBasis else { throw DomainValidationError.conflict }
        }
        self.query = query
        self.readBasis = readBasis
        self.inputs = inputs.sorted { $0.record.reference.calculationOrder < $1.record.reference.calculationOrder }
        gaps = CalculationDateValidation.gaps(query: query, inputs: inputs, eligibility: dateEligibility)
            .union(CalculationDependencies.missing(inputs))
            .union(try CalculationDependencies.missingFields(inputs))

        self.dateEligibility = dateEligibility
    }

    public func requireCurrent(_ current: CalculationReadBasis) throws {
        guard readBasis == current else { throw DomainValidationError.conflict }
    }
}
