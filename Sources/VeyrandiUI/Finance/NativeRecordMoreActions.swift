#if os(iOS)
    import VeyrandiApplication
    import VeyrandiCore

    /// What the record page can offer for one record. Amount forms stay closed while amounts are hidden.
    struct NativeRecordMoreActions {
        let category: Bool
        let duplicate: Bool
        let refund: Bool
        let split: Bool
        let undoSplit: Bool
        var any: Bool { category || duplicate || refund || split || undoSplit }

        init(event: LedgerEvent, hidden: Bool) {
            let simple = NativeRecordActions.canEdit(event)
            let classified = event.components.count == 1 && !NativeRecordSplit.isSplit(event)
            category =
                !hidden && classified
                && [.expense, .income, .refund].contains(event.components.first?.purpose)
            duplicate = simple
            refund = !hidden && NativePurchaseRefund.canRefund(event)
            split = !hidden && NativeRecordSplit.canSplit(event)
            undoSplit = NativeRecordSplit.isSplit(event)
        }
    }
#endif
