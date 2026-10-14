public import VeyrandiCore

public struct NativeInvestmentOpeningValues: Hashable, Sendable {
    public let quantity: ExactDecimal
    public let ownershipPercent: ExactDecimal
    public let cost: Money?
}
extension NativeInvestmentOpeningPreparation {
    /// Editable original facts. Percent conversion remains at the Application boundary.
    public static func originalValues(_ source: InvestmentHoldingPlan) throws -> NativeInvestmentOpeningValues {
        return try .init(
            quantity: source.position.basis.quantity,
            ownershipPercent: source.position.basis.ownership.scaledByPowerOfTen(2),
            cost: source.position.basis.cost)
    }
}
