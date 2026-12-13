#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanEntrySeed: Hashable {
        let payment: NativeEntryPlanPayment
        let amount: Money?
        let currency: Currency
        let note: String
        let category: EntityID<VeyrandiCore.Category>?

        init?(_ plan: NativePlan, figures: NativePlanFigures, book: LedgerBook?, hidden: Bool) {
            guard let unpaid = NativePlanRecords.firstUnpaidStage(plan, paidByStage: figures.paidByStage),
                Self.unit(unpaid.left.currency, book: book) != nil
            else { return nil }
            payment = .init(plan: plan.id, stage: unpaid.stage.id, refundable: unpaid.stage.refundable)
            amount = hidden ? nil : unpaid.left
            currency = unpaid.left.currency
            note = plan.name
            category = unpaid.stage.refundable ? nil : plan.category
        }

        static func unit(_ currency: Currency, book: LedgerBook?) -> ScopedReference<AccountUnit>? {
            guard let book,
                let unit = book.units.first(where: { unit in
                    unit.currency == currency && unit.metadata.state.isActive
                        && book.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive }
                })
            else { return nil }
            return .init(spaceID: book.spaceID, id: unit.id)
        }
    }

    struct NativePurchaseEntrySeed: Hashable {
        let amount: Money?
        let currency: Currency
        let note: String
        let category: EntityID<VeyrandiCore.Category>?
    }
#endif
