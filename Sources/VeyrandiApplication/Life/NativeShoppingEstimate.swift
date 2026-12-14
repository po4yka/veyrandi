public import Foundation
public import VeyrandiCore

public struct NativeShoppingEstimate: Hashable, Sendable {
    public let knownSubtotal: Money
    public let total: Money?
    public let unknownPrices: [UUID]

    public init(_ list: NativeShoppingList) throws {
        var known = ExactDecimal.zero
        var gaps: [UUID] = []
        for item in list.items where item.inBasket {
            guard let line = try Self.line(item) else {
                gaps.append(item.id)
                continue
            }
            known = try known.adding(line)
        }
        knownSubtotal = try Money(known, currency: list.currency).rounded()
        total = gaps.isEmpty ? knownSubtotal : nil
        unknownPrices = gaps
    }

    public static func line(_ item: NativeShoppingItem) throws -> ExactDecimal? {
        try amounts(item)?.total
    }

    public struct LinePreview: Hashable, Sendable {
        public let beforeTax: Money
        public let tax: Money?
        public let total: Money
    }

    public static func preview(_ item: NativeShoppingItem) throws -> LinePreview? {
        guard let price = item.unitPrice else { return nil }
        try item.discount?.require(currency: price.currency)
        guard try !discountExceedsLine(item), let values = try amounts(item) else { return nil }
        let beforeTax = try Money(values.net, currency: price.currency).rounded()
        let tax = try Money(values.total.subtracting(values.net), currency: price.currency).rounded()
        let total = try Money(values.total, currency: price.currency).rounded()
        let showsBreakdown = try !tax.isZero && beforeTax.adding(tax) == total
        return .init(beforeTax: beforeTax, tax: showsBreakdown ? tax : nil, total: total)
    }

    private static func amounts(_ item: NativeShoppingItem) throws -> (net: ExactDecimal, total: ExactDecimal)? {
        guard let price = item.unitPrice else { return nil }
        let gross = try price.amount.multiplied(by: item.quantity)
        let net = max(.zero, try gross.subtracting(item.discount?.amount ?? .zero))
        let tax = try (item.taxPercent ?? .zero).divided(by: ExactDecimal(integer: 100))
        return (net, try net.multiplied(by: ExactDecimal.one.adding(tax)))
    }

    public static func discountExceedsLine(_ item: NativeShoppingItem) throws -> Bool {
        guard let price = item.unitPrice, let discount = item.discount else { return false }
        return discount.amount > (try price.amount.multiplied(by: item.quantity))
    }
}
