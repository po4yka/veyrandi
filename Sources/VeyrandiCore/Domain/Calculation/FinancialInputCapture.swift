public enum FinancialInputCapture {
    public static func record<Record: DomainEntity>(
        _ reference: ScopedReference<Record>, metadata: RecordMetadata, values: [CalculationInputValue] = []
    ) throws -> CalculationInputRevision {
        try metadata.require(spaceID: reference.spaceID)
        return CalculationInputRevision(
            reference: EntityPointer(reference),
            revision: metadata.revision, values: values)
    }
}

extension FinancialInputCapture {
    /// Captures a record in the space of its own metadata, so the reference cannot disagree with it.
    public static func record<Record: DomainEntity>(
        _ id: EntityID<Record>, metadata: RecordMetadata, values: [CalculationInputValue] = []
    ) -> CalculationInputRevision {
        CalculationInputRevision(
            reference: EntityPointer(ScopedReference(spaceID: metadata.spaceID, id: id)),
            revision: metadata.revision, values: values)
    }
}

extension FinancialCalculationResult where Value == ExactQuantity {
    public func inputValue(name: String, currentReadBasis: CalculationReadBasis) throws -> CalculationInputValue {
        try requireCurrent(currentReadBasis)
        try PlanningValidation.name(name)
        if let value, gaps.isEmpty { return .exact(name: name, value: value) }
        return .missing(
            name: name, reason: gaps.isEmpty ? "unavailable financial result" : gaps.joined(separator: "; "))
    }
}
