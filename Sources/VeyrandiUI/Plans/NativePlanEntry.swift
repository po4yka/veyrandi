#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanEntrySeed: Hashable {
        let payment: NativeEntryPlanPayment
        let amount: Money?
        let currency: Currency
        let note: String
        let category: EntityID<VeyrandiCore.Category>?

        init?(_ plan: NativePlan, figures: NativePlanFigures, book: LedgerBook?, hidden: Bool) {
            let unpaid: NativePlanRecords.UnpaidStage?
            do {
                unpaid = try NativePlanRecords.firstUnpaid(plan, paidByStage: figures.paidByStage)
            } catch {
                NativeFailureLog.record("Plan first unpaid stage", error)
                return nil
            }
            guard let unpaid, Self.unit(unpaid.left.currency, book: book) != nil else { return nil }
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

    extension NativeEntrySession {
        func startPlanPayment(_ seed: NativePlanEntrySeed, date: FinancialDate, locale: Locale) async {
            await loadDrafts()
            if let waiting = retained.first(where: { $0.planPayment == seed.payment }) {
                await resume(waiting)
                return
            }
            await startFilled(
                .init(amount: seed.amount, currency: seed.currency, note: seed.note, category: seed.category),
                payment: seed.payment, date: date, locale: locale)
        }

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
                if payment?.refundable == true { input.category = nil }
                input.planPayment = payment
            }
        }

        func finishPlanLink(life: NativeLifeSession?, referenceDate: Date?) async -> Bool {
            guard saved, let value = draft, let payment = value.planPayment else { return true }
            guard let life, let plans = life.book?.plans, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate), let prepared = value.prepared,
                read.ledger.journal.contains(where: { $0.command == prepared.command })
            else { return false }
            let instant = NativeFinancialDay.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            let link: NativePlanRecords.Link
            do {
                link = try NativePlanRecords.linkNewRecord(
                    value.eventID, payment: payment, plans: plans, read: read, context: context)
            } catch {
                NativeFailureLog.record("Plan payment link", error)
                return false
            }
            guard await life.updatePlan(payment.plan, { $0.payments = link.plan.payments }) else { return false }
            if let command = link.command {
                guard await ledger.commitOnce(command, expectedBasis: read.basis, at: instant) else { return false }
            }
            return await abandonOverviewLink()
        }
    }

    extension NativeEntrySession {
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
