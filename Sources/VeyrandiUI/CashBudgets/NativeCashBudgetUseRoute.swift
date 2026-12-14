#if os(iOS)
    import Foundation
    import VeyrandiApplication

    struct CashBudgetUseRoute: Identifiable {
        let input: NativeCashBudgetUseInput
        var id: UUID { input.operationID }
    }
#endif
