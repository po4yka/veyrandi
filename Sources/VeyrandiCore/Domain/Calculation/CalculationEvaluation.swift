public struct CalculationEvaluation: Hashable, Sendable {
    public let program: CalculationProgram
    public let basis: CalculationBasis
    public let trace: [CalculationTraceStep]
    public let output: CalculationDatum
    public let definition: CalculationDefinition
    public let result: CalculationResult

    public func makeSnapshot(
        metadata: RecordMetadata, id: EntityID<CalculationSnapshot> = EntityID(),
        currentReadBasis: CalculationReadBasis
    ) throws -> CalculationSnapshot {
        try basis.requireCurrent(currentReadBasis)
        try metadata.require(spaceID: basis.readBasis.spaceID)
        guard metadata.state.isActive, metadata.revision == .initial else {
            throw DomainValidationError.invalidState("snapshot metadata")
        }
        return CalculationSnapshot(id: id, metadata: metadata, evaluation: self)
    }
}

enum CalculationProjection {
    static func result(
        _ output: CalculationDatum, omissions: Set<CalculationGap>, currency: Currency
    ) throws -> CalculationResult {
        let coverage: CalculationCoverage = omissions.isEmpty ? .complete : .partial(missing: descriptions(omissions))
        switch output {
        case .missing(let gaps):
            let reason = descriptions(gaps).joined(separator: "; ")
            return try CalculationResult(value: .unavailable(reason: reason), coverage: .unavailable(reason: reason))
        case .quantity(let value):
            if case .money(let unit) = value.unit, unit != currency { throw DomainValidationError.currencyMismatch }
            return try CalculationResult(value: .exactQuantity(value), coverage: coverage)
        case .ratio(let value): return try CalculationResult(value: .exactRatio(value), coverage: coverage)
        case .date(let value): return try CalculationResult(value: .date(value), coverage: coverage)
        default: throw DomainValidationError.invalidValue("calculation output type")
        }
    }

    /// The display bound for gap text. The structured gaps stay complete in the basis and the trace.
    static let descriptionLimit = 10

    static func descriptions(_ gaps: Set<CalculationGap>) -> [String] {
        let sorted = gaps.map(\.stableDescription).sorted()
        guard sorted.count > descriptionLimit else { return sorted }
        return Array(sorted.prefix(descriptionLimit)) + ["and \(sorted.count - descriptionLimit) more gaps"]
    }
}
