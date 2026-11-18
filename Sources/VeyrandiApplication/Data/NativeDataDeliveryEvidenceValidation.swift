import VeyrandiCore

extension NativeDataSourceEvidence {
    func requireDelivery(books: [NativeDataBookSnapshot]) throws {
        guard Set(deliveryHistory.map { $0.identity.artifactID }).count == deliveryHistory.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let sources = books.map(\.source)
        for history in deliveryHistory {
            for fact in history.facts {
                guard let current = sources.first(where: { $0.basis.spaceID == fact.basis.spaceID }) else {
                    throw DomainValidationError.scopeMismatch
                }
                try Self.requireHistorical(fact, current: current)
            }
        }
        let selectedOrigins = Set(
            sources.map { $0.basis.spaceID }
                + books.flatMap { $0.importedSources.map { $0.source.basis.spaceID } })
        for origin in books.flatMap(\.importedSources) {
            for history in origin.deliveryHistory {
                guard Set(history.facts.map { $0.basis.spaceID }).isSubset(of: selectedOrigins) else {
                    throw DomainValidationError.scopeMismatch
                }
            }
        }
    }

    func requireOriginalDelivery(source: FinancialEngineRead) throws {
        guard Set(deliveryHistory.map { $0.identity.artifactID }).count == deliveryHistory.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for history in deliveryHistory {
            guard let fact = history.facts.first(where: { $0.basis.spaceID == source.basis.spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            try Self.requireHistorical(fact, current: source)
        }
    }

    /// An earlier or equal read of the same store. A rebuilt book can repeat an earlier store generation, so the
    /// store generation orders reads only inside one access generation.
    private static func requireHistorical(_ fact: FinancialEngineRead, current: FinancialEngineRead) throws {
        let basis = fact.basis, expected = current.basis
        guard basis.principal == expected.principal, basis.storeID == expected.storeID,
            basis.spaceID == expected.spaceID
        else { throw DomainValidationError.scopeMismatch }
        let access = basis.accessRevision.generation, currentAccess = expected.accessRevision.generation
        guard access < currentAccess || (access == currentAccess && basis.storeGeneration <= expected.storeGeneration)
        else { throw DomainValidationError.scopeMismatch }
    }
}
