import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct NativeRefundPurchaseInput: Identifiable {
    let event: LedgerEvent
    var id: EntityID<LedgerEvent> { event.id }
    var received = ""
    var covered = ""

    struct Context {
        let primary: LedgerEvent
        let total: Money
        let allowExcess: Bool
        let read: LedgerBook
        let locale: Locale
        let day: FinancialDate
    }

    static func allocations(_ values: [Self], in context: Context) throws -> [NativeRefundPurchaseAllocation]? {
        let (primary, total, allowExcess, read, locale, day) = (
            context.primary, context.total, context.allowExcess, context.read, context.locale, context.day
        )
        guard !values.isEmpty || allowExcess else { return nil }
        var remainder = total
        var result = try values.map { value in
            guard let purchase = value.event.components.first(where: { $0.purpose == .expense }) else {
                throw DomainValidationError.missingReference("refund purchase")
            }
            let received = try LocalizedMoneyInput.parse(value.received, currency: total.currency, locale: locale)
            let covered =
                try purchase.amount.currency == total.currency
                ? received
                : LocalizedMoneyInput.parse(value.covered, currency: purchase.amount.currency, locale: locale)
            remainder = try remainder.subtracting(received)
            return try NativeRefundPurchaseAllocation(
                purchase: value.id, received: received, coveredAmount: covered, on: day)
        }
        try remainder.requirePositive()
        result.append(try .init(purchase: primary.id, received: remainder, coveredAmount: remainder, on: day))
        if !allowExcess {
            for allocation in result {
                guard let purchase = read.events.first(where: { $0.id == allocation.purchase }),
                    let left = try NativePurchaseRefund.remaining(of: purchase, in: read),
                    allocation.covered.purchaseMoney.amount <= left.amount
                else { throw DomainValidationError.invalidValue("refund amount or date") }
            }
        }
        return result
    }
}
