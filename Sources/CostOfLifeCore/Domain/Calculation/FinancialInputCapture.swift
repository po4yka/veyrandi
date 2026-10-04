public enum FinancialInputCapture {
    public static func record<Record: DomainEntity>(
        _ reference: ScopedReference<Record>, metadata: RecordMetadata, values: [CalculationInputValue] = []
    ) -> CalculationInputRevision {
        CalculationInputRevision(
            reference: EntityPointer(reference),
            revision: metadata.revision, values: values)
    }
}

extension FinancialCalculationResult where Value == ExactQuantity {
    public func inputValue(name: String) throws -> CalculationInputValue {
        try PlanningValidation.name(name)
        if let value, gaps.isEmpty { return .exact(name: name, value: value) }
        return .missing(
            name: name, reason: gaps.isEmpty ? "unavailable financial result" : gaps.joined(separator: "; "))
    }
}
