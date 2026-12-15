#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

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
                let today = ledger.financialDay(referenceDate), let prepared = value.prepared,
                read.hasAcceptedReceipt(for: prepared.command, from: prepared.basis)
            else { return false }
            let instant = ledger.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            guard
                let link = NativePlanRecords.newRecordLink(
                    value.eventID, payment: payment, plans: plans, read: read, context: context)
            else { return false }
            let funding = link.command.map { NativePlanFundingPrepared(command: $0, expectedBasis: read.basis) }
            guard let previous = plans.first(where: { $0.id == payment.plan }),
                await life.savePlan(link.plan, replacing: previous, funding: funding, ledger: ledger, at: instant)
            else { return false }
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
                    guard await life.updatePlan(plan.id, at: ledger.instant(nil), { $0.payments = next.payments })
                    else { return false }
                }
            }
            return await abandonOverviewLink()
        }
    }
#endif
