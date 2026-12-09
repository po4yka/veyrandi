public import Foundation

public enum PriceOrigin: Hashable, Sendable { case manual, provider(identifier: String, vintage: String) }

public struct PriceBasis: Hashable, Sendable {
    public let unitPrice: Money
    public let financialDate: FinancialDate
    public let observedAt: Date
    public let expiresAt: Date?
    public let origin: PriceOrigin

    public init(
        unitPrice: Money, financialDate: FinancialDate, observedAt: Date, expiresAt: Date? = nil, origin: PriceOrigin
    ) throws {
        try PlanningValidation.nonnegative(unitPrice)
        guard observedAt.timeIntervalSinceReferenceDate.isFinite,
            expiresAt.map({ $0.timeIntervalSinceReferenceDate.isFinite && $0 >= observedAt }) ?? true
        else {
            throw DomainValidationError.outOfRange("quote time")
        }
        if case .provider(let identifier, let vintage) = origin {
            try PlanningValidation.name(identifier)
            try PlanningValidation.name(vintage)
        }
        self.unitPrice = unitPrice
        self.financialDate = financialDate
        self.observedAt = observedAt
        self.expiresAt = expiresAt
        self.origin = origin
    }
}
