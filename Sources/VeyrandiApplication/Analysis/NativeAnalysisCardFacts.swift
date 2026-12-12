public import VeyrandiCore

public struct NativeWorkAnalysis: Hashable, Sendable {
    public let cost: Money
    public let hours: ExactDecimal
    public let pay: NativeWorkPayBasis
    public let converted: Bool
    public let rounded: Bool

    public init(cost: Money, hours: ExactDecimal, pay: NativeWorkPayBasis, converted: Bool, rounded: Bool) throws {
        guard !cost.isNegative, !hours.isNegative,
            try ExactRational(hours).quantized(using: .init(scale: 2)).value == hours
        else { throw NativeAnalysisFailure.invalidOutput }
        self.cost = cost
        self.hours = hours
        self.pay = pay
        self.converted = converted
        self.rounded = rounded
    }

    public init?(resolved: NativeWorkResolved, result: NativeWorkResult) {
        guard let hours = result.workHours.quantizedIfRepresentable(scale: 2) else { return nil }
        self.cost = resolved.cost
        self.hours = hours.value
        self.pay = resolved.pay
        self.converted = resolved.bases.contains { $0.earnings.currency != resolved.cost.currency }
        self.rounded = hours.wasRounded
    }
}

public struct NativeSpendingTotals: Hashable, Sendable {
    public let current: Money
    public let previous: Money
    public let change: Money
    public let estimates: NativeSpendingEstimates

    public init(current: Money, previous: Money, change: Money, estimates: NativeSpendingEstimates) throws {
        try previous.require(currency: current.currency)
        try change.require(currency: current.currency)
        self.current = current
        self.previous = previous
        self.change = change
        self.estimates = estimates
    }

    init(current: ExactQuantity, previous: ExactQuantity, estimates: NativeSpendingEstimates, rounded: inout Bool)
        throws
    {
        guard case .money(let currency) = current.unit else { throw DomainValidationError.currencyMismatch }
        func amount(_ value: ExactQuantity) throws -> Money {
            let result = try MoneyCalculations.quantize(value, using: .init(scale: currency.minorUnits))
            if result.quantization.wasRounded { rounded = true }
            return result.money
        }
        try self.init(
            current: amount(current), previous: amount(previous), change: amount(current.subtracting(previous)),
            estimates: estimates)
    }
}
