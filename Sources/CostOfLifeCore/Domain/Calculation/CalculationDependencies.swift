enum CalculationDependencies {
    static func requireMembership(query: CalculationQuery, inputs: [ResolvedCalculationInput]) throws {
        let map = Dictionary(uniqueKeysWithValues: inputs.map { ($0.record.reference, $0.dependencies) })
        var reachable = Set(query.selection)
        var frontier = reachable
        while !frontier.isEmpty {
            let next = Set(frontier.flatMap { map[$0] ?? [] }).subtracting(reachable)
            reachable.formUnion(next)
            frontier = next
        }
        guard inputs.allSatisfy({ reachable.contains($0.record.reference) }) else {
            throw DomainValidationError.invalidValue("unrelated calculation input")
        }
    }

    static func missingFields(_ inputs: [ResolvedCalculationInput]) throws -> Set<CalculationGap> {
        var gaps: Set<CalculationGap> = []
        for input in inputs {
            for value in input.record.values {
                if case .missing(let name, let reason) = value {
                    gaps.insert(
                        .missingField(
                            try CalculationFieldKey(reference: input.record.reference, name: name), reason: reason))
                }
            }
        }
        return gaps
    }

    static func missing(_ inputs: [ResolvedCalculationInput]) -> Set<CalculationGap> {
        let references = Set(inputs.map(\.record.reference))
        var gaps: Set<CalculationGap> = []
        for input in inputs {
            for dependency in input.dependencies where !references.contains(dependency) {
                gaps.insert(.missingDependency(owner: input.record.reference, dependency: dependency))
            }
        }
        return gaps
    }
}
