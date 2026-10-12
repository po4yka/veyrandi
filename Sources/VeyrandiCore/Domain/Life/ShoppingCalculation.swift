import Foundation

public struct ShoppingCalculationRead: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let list: ShoppingList
    public let items: [ShoppingItem]

    public init(context: FinancialCalculationContext, list: ShoppingList, items: [ShoppingItem]) {
        self.context = context
        self.list = list
        self.items = items
    }
}

public struct ShoppingEstimate: Hashable, Sendable {
    public let read: ShoppingCalculationRead
    public let total: ExactQuantity
    public let checkedTotal: ExactQuantity
    public let estimatedItems: [ScopedReference<ShoppingItem>]
}

extension LifeCalculationEngine {
    public static func shopping(
        _ read: ShoppingCalculationRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<ShoppingEstimate> {
        try read.context.requireCurrent(currentReadBasis)
        try read.list.metadata.require(spaceID: read.context.basis.spaceID)
        try PlanningValidation.unique(read.items.map(\.id))
        guard read.items.count <= 10000 else { throw DomainValidationError.outOfRange("shopping items") }
        let linked = Set(read.list.items.map(\.id))
        guard linked.isSubset(of: Set(read.items.map(\.id))) else {
            throw DomainValidationError.missingReference("shopping list items")
        }
        var total = MoneyCalculations.quantity(Money(.zero, currency: read.context.reportingCurrency))
        var checked = total
        var selected: [ScopedReference<ShoppingItem>] = []
        var gaps: [String] = []
        for item in read.items.sorted(by: { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }) {
            try item.metadata.require(spaceID: read.context.basis.spaceID)
            if !linked.contains(item.id) {
                guard !item.metadata.state.hasFinancialEffect else {
                    throw DomainValidationError.missingReference("shopping list items")
                }
                continue
            }
            guard item.list.id == read.list.id else { throw DomainValidationError.missingReference("shopping list") }
            guard item.metadata.state.hasFinancialEffect else { continue }
            guard let amount = try shoppingAmount(item.definition.pricing, context: read.context) else {
                gaps.append("shopping item: " + item.id.rawValue.uuidString)
                continue
            }
            total = try total.adding(amount)
            if item.definition.checked { checked = try checked.adding(amount) }
            selected.append(.init(spaceID: read.context.basis.spaceID, id: item.id))
        }
        return try FinancialCalculationResult(
            context: ShoppingCapture.context(read), formula: "shopping",
            value: ShoppingEstimate(read: read, total: total, checkedTotal: checked, estimatedItems: selected),
            gaps: gaps)
    }

    private static func shoppingAmount(
        _ pricing: ShoppingPricing, context: FinancialCalculationContext
    ) throws -> ExactQuantity? {
        guard let price = pricing.unitPrice, let converted = try context.converted(price) else { return nil }
        var amount = try converted.scaled(by: ExactRational(pricing.quantity))
        if let discount = pricing.discount {
            guard let convertedDiscount = try context.converted(discount) else { return nil }
            amount = try amount.subtracting(convertedDiscount)
        }
        guard !amount.value.isNegative else { throw DomainValidationError.outOfRange("shopping discount") }
        let taxFactor = try ExactRational.one.adding(ExactRational(pricing.userTaxRate ?? .zero))
        return try amount.scaled(by: taxFactor)
    }
}
