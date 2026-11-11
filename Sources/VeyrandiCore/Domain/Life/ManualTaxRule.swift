public enum ManualTaxMethod: Hashable, Sendable { case rate(ExactDecimal), fixed(Money) }

public struct ManualTaxRule: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ManualTaxRule"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let effective: FinancialDateRange
    public let method: ManualTaxMethod

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        effective: FinancialDateRange, method: ManualTaxMethod
    ) throws {
        try PlanningValidation.name(name)
        switch method {
        case .rate(let value): try PlanningValidation.fraction(value)
        case .fixed(let money):
            try PlanningValidation.nonnegative(money)
            try money.requireEntryPrecision()
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.effective = effective
        self.method = method
    }
}
