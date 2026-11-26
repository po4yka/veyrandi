public import VeyrandiCore

public struct NativeRefundPurchaseAllocation: Sendable, Hashable {
    public let purchase: EntityID<LedgerEvent>
    public let refundAmount: Money
    public let covered: RefundCoverageBasis

    public init(purchase: EntityID<LedgerEvent>, refundAmount: Money, covered: RefundCoverageBasis) {
        self.purchase = purchase
        self.refundAmount = refundAmount
        self.covered = covered
    }
    public init(purchase: EntityID<LedgerEvent>, received: Money, coveredAmount: Money, on date: FinancialDate) throws {
        let conversion = try NativePurchaseRefund.returnedMoney(
            coveredAmount,
            credited: coveredAmount.currency == received.currency ? nil : received, currency: received.currency,
            on: date)
        self.init(
            purchase: purchase, refundAmount: received,
            covered: try .init(purchaseMoney: coveredAmount, conversionBasis: conversion.rate))
    }

    static func links(_ coverage: [Self], in book: LedgerBook, component: EventComponent, on day: FinancialDate) throws
        -> [RefundLink]
    {
        let links = try coverage.map { item in
            guard let target = book.events.first(where: { $0.id == item.purchase && $0.metadata.state.isActive }),
                let purchase = target.components.first(where: { $0.purpose == .expense }),
                target.dates.financialDate <= day
            else { throw DomainValidationError.missingReference("refund purchase") }
            try item.covered.purchaseMoney.require(currency: purchase.amount.currency)
            return try RefundLink(
                metadata: component.metadata,
                allocation: .init(
                    refund: .init(spaceID: book.spaceID, id: component.id),
                    purchase: .init(spaceID: book.spaceID, id: purchase.id), amount: item.refundAmount,
                    coverageBasis: item.covered),
                received: component.amount)
        }
        try RefundLink.validateAllocations(
            links, refund: .init(spaceID: book.spaceID, id: component.id), received: component.amount)
        return links
    }

}

extension NativePurchaseRefund {
    public struct CategoryShare: Identifiable, Sendable {
        public let id: EntityID<ClassificationSplit>
        public let part: NativeRecordSplitPart
    }

    public static func shares(
        of expense: LedgerEvent, amount: Money, in book: LedgerBook,
        categories: [EntityID<ClassificationSplit>: EntityID<Category>?] = [:]
    ) throws -> [CategoryShare] {
        guard let original = expense.components.first(where: { $0.purpose == .expense }),
            let remaining = try remaining(of: expense, in: book)
        else { return [] }
        let parts = expense.content.classifications.filter { $0.component.id == original.id }
        guard !parts.isEmpty else { return [] }
        let refunded =
            try amount.currency == remaining.currency
            ? original.amount.subtracting(remaining) : Money(.zero, currency: amount.currency)
        let weights = try parts.map { try WeightedShare(recipientID: $0.id.rawValue, weight: $0.amount.amount) }
        let total = try amount.adding(refunded)
        let after = try MoneyAllocator.allocate(total, shares: weights)
        var values = after.map(\.amount)
        if !refunded.isZero {
            let before = try MoneyAllocator.allocate(refunded, shares: weights)
            let difference = try zip(after, before).map { try $0.amount.subtracting($1.amount) }
            values =
                difference.contains(where: \.isNegative)
                ? try MoneyAllocator.allocate(amount, shares: weights).map(\.amount) : difference
        }
        return zip(parts, values).compactMap { part, value in
            guard value.isPositive else { return nil }
            let category = categories[part.id].map {
                $0.map { ScopedReference<Category>(spaceID: book.spaceID, id: $0) }
            }
            return .init(id: part.id, part: .init(amount: value, category: category ?? part.category))
        }
    }

    static func allocationParts(_ allocations: [NativeRefundPurchaseAllocation], total: Money, book: LedgerBook) throws
        -> [NativeRecordSplitPart]
    {
        var remainder = total
        var parts: [NativeRecordSplitPart] = []
        for item in allocations {
            guard let purchase = book.events.first(where: { $0.id == item.purchase }) else {
                throw DomainValidationError.missingReference("refund purchase")
            }
            let assigned = try shares(of: purchase, amount: item.refundAmount, in: book)
            parts += assigned.isEmpty ? [.init(amount: item.refundAmount, category: nil)] : assigned.map(\.part)
            remainder = try remainder.subtracting(item.refundAmount)
        }
        if remainder.isPositive { parts.append(.init(amount: remainder, category: nil)) }
        return parts
    }
}
