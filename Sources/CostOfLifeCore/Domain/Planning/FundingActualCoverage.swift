/// Evidence for one aggregate native posting. Quantization occurs once after exact conversion and addition.
public struct FundingActualCoverage: Hashable, Sendable {
    public let component: ScopedReference<EventComponent>
    public let exactNative: ExactQuantity
    public let postedNative: ExactQuantity
    public let quantization: QuantizedDecimal?
    public let roundingResidual: ExactQuantity
    public let limit: Money
}
