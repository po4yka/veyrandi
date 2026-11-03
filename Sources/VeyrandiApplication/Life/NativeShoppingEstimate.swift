public import Foundation
public import VeyrandiCore

/// The estimate of the items in the basket. Each line is exact; the sum is rounded once, half-even, to the list
/// currency. An unknown price is a gap, never zero.
public struct NativeShoppingEstimate: Hashable, Sendable {
    /// The rounded sum of the lines in the basket that have a price.
    public let knownSubtotal: Money
    /// The basket estimate. Nil when an item in the basket has an unknown price.
    public let total: Money?
    /// The items in the basket without a price, in list order.
    public let unknownPrices: [UUID]

    public init(_ list: NativeShoppingList) throws {
        var known = ExactDecimal.zero
        var gaps: [UUID] = []
        for item in list.items where item.inBasket && !item.removed {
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

    /// (unit price × quantity − discount, at least zero) × (1 + tax ÷ 100), exact and not rounded. Nil when the
    /// price is unknown.
    public static func line(_ item: NativeShoppingItem) throws -> ExactDecimal? {
        guard let price = item.unitPrice else { return nil }
        let gross = try price.amount.multiplied(by: item.quantity)
        let net = max(.zero, try gross.subtracting(item.discount?.amount ?? .zero))
        let tax = try (item.taxPercent ?? .zero).divided(by: ExactDecimal(integer: 100))
        return try net.multiplied(by: ExactDecimal.one.adding(tax))
    }

    /// True when the discount is more than the unit price times the quantity.
    public static func discountExceedsLine(_ item: NativeShoppingItem) throws -> Bool {
        guard let price = item.unitPrice, let discount = item.discount else { return false }
        return discount.amount > (try price.amount.multiplied(by: item.quantity))
    }
}
