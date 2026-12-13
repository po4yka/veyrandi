#if os(iOS)
    import Foundation
    import VeyrandiCore

    enum EntrySource {
        case edit(LedgerEvent), draft(UUID), template(EntryTemplate), duplicate(LedgerEvent)
        case planPayment(NativePlanEntrySeed)
        case purchase(NativePurchaseEntrySeed)
        case account(ScopedReference<AccountUnit>, cover: Money?)
    }
#endif
