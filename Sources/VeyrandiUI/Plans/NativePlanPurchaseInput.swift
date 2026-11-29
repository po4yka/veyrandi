#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanPurchaseInput {
        let amount: String
        let fees: String
        let quantity: Int
        let feesIncluded: Bool

        func total(currency: Currency, locale: Locale) -> Money? {
            guard let price = LocalizedMoneyInput.money(amount, currency: currency, locale: locale) else { return nil }
            var extra: Money?
            if !fees.trimmingCharacters(in: .whitespaces).isEmpty {
                guard let entered = LocalizedMoneyInput.money(fees, currency: currency, locale: locale) else {
                    return nil
                }
                extra = entered
            }
            do {
                return try NativePlanPurchase(quantity: quantity, price: price, fees: extra, feesIncluded: feesIncluded)
                    .total()
            } catch {
                NativeFailureLog.record("Plan purchase total", error)
                return nil
            }
        }
    }
#endif
