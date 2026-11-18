#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// What the entry form opens with for the first unpaid stage of a plan. Hidden amounts leave the amount empty.
    struct NativePlanEntrySeed: Hashable {
        let payment: NativeEntryPlanPayment
        let amount: Money?
        let currency: Currency
        let note: String
        let category: EntityID<VeyrandiCore.Category>?

        /// Nil when no stage waits for a payment or no active account can pay in the currency of the stage.
        init?(_ plan: NativePlan, book: LedgerBook?, hidden: Bool) {
            guard let unpaid = try? NativePlanRecords.firstUnpaid(plan),
                Self.unit(unpaid.left.currency, book: book) != nil
            else { return nil }
            payment = .init(plan: plan.id, stage: unpaid.stage.id)
            amount = hidden ? nil : unpaid.left
            currency = unpaid.left.currency
            note = plan.name
            category = plan.category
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

    /// What the Expense form opens with for a purchase. Hidden amounts leave the amount empty.
    struct NativePurchaseEntrySeed: Hashable {
        let amount: Money?
        let currency: Currency
        let note: String
        let category: EntityID<VeyrandiCore.Category>?
    }

    extension NativeEntrySession {
        func startPlanPayment(_ seed: NativePlanEntrySeed, date: FinancialDate, locale: Locale) async {
            // A draft that still waits for this stage comes first: a second record would pay the stage twice.
            await loadDrafts()
            if let waiting = retained.first(where: { $0.planPayment == seed.payment }) {
                await resume(waiting)
                return
            }
            await startFilled(
                .init(amount: seed.amount, currency: seed.currency, note: seed.note, category: seed.category),
                payment: seed.payment, date: date, locale: locale)
        }

        /// Opens the Expense form with what a purchase decision knows. It links nothing: the saved record gets a
        /// match card on its page, and the person confirms it there.
        func startFilled(
            _ seed: NativePurchaseEntrySeed, payment: NativeEntryPlanPayment? = nil, date: FinancialDate, locale: Locale
        ) async {
            await start(date: date, locale: locale)
            let book = ledger.book
            updateInput { input in
                let current = book?.units.first { $0.id == input.source?.id }?.currency
                if current != seed.currency { input.source = NativePlanEntrySeed.unit(seed.currency, book: book) }
                input.amountCurrency = seed.currency
                input.amountText = seed.amount.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                input.note = seed.note
                if let category = seed.category, let book,
                    book.catalog.categories.contains(where: { $0.id == category && $0.metadata.state.isActive })
                {
                    input.category = .init(spaceID: book.spaceID, id: category)
                }
                input.planPayment = payment
            }
        }

        /// Writes the plan link of the accepted record. The draft stays recoverable until the link is durable, and a
        /// retry changes nothing that already saved.
        func finishPlanLink(life: NativeLifeSession?, referenceDate: Date?) async -> Bool {
            guard saved, let value = draft, let payment = value.planPayment else { return true }
            guard let life, let plans = life.book?.plans, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate), let prepared = value.prepared,
                read.ledger.journal.contains(where: { $0.command == prepared.command })
            else { return false }
            let instant = NativeFinancialDay.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            guard
                let link = try? NativePlanRecords.linkNewRecord(
                    value.eventID, payment: payment, plans: plans, read: read, context: context)
            else { return false }
            guard await life.updatePlan(payment.plan, { $0.payments = link.plan.payments }) else { return false }
            if let command = link.command {
                guard await ledger.commitOnce(command, expectedBasis: read.basis, at: instant) else { return false }
            }
            return await abandonOverviewLink()
        }
    }

    extension NativeEntrySession {
        /// Ends the wait for a plan link. A link that saved before its funding use failed is removed with it.
        func keepRecordWithoutPlan(life: NativeLifeSession?) async -> Bool {
            if let value = draft, let payment = value.planPayment, let life, let read = ledger.financialRead,
                let plan = life.book?.plans.first(where: { $0.id == payment.plan })
            {
                let next = NativePlanRecords.planWithoutNewRecord(
                    value.eventID, payment: payment, plan: plan, read: read)
                if next.payments != plan.payments {
                    guard await life.updatePlan(plan.id, { $0.payments = next.payments }) else { return false }
                }
            }
            return await abandonOverviewLink()
        }
    }

    /// The plan and the stage that this record pays.
    struct NativePlanEntryContext: View {
        let payment: NativeEntryPlanPayment?
        @Environment(\.nativeLifeSession) private var life

        @ViewBuilder var body: some View {
            if let payment, let plan = life?.book?.plans.first(where: { $0.id == payment.plan }),
                let stage = plan.stages.first(where: { $0.id == payment.stage })
            {
                Section {
                    Text(verbatim: "\(plan.name) · \(stage.name)")
                        .accessibilityIdentifier("native.entry.plan")
                }
            }
        }
    }
#endif
