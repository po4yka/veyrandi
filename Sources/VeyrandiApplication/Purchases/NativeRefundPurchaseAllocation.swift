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
    static func allocationParts(_ allocations: [NativeRefundPurchaseAllocation], total: Money, book: LedgerBook) throws
        -> [NativeRecordSplitPart]
    {
        var remainder = total
        var parts: [NativeRecordSplitPart] = []
        for item in allocations {
            guard let purchase = book.events.first(where: { $0.id == item.purchase }),
                let expense = purchase.components.first(where: { $0.purpose == .expense }),
                let remaining = try remaining(of: purchase, in: book)
            else { throw DomainValidationError.missingReference("refund purchase") }
            let earlier = try expense.amount.subtracting(remaining)
            parts += try shares(
                of: purchase, amount: item.refundAmount, refunded: earlier.currency == total.currency ? earlier : nil)
            remainder = try remainder.subtracting(item.refundAmount)
        }
        if remainder.isPositive { parts.append(.init(amount: remainder, category: nil)) }
        return parts
    }
}
