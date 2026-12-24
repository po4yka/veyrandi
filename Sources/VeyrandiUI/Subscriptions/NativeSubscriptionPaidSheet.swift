#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionPaidRoute: Identifiable {
        let id = UUID()
        let owner: EntityID<Subscription>
        let due: NativeSubscriptionDue
        let currency: Currency
    }

    struct NativeSubscriptionPaidSheet: View {
        let route: NativeSubscriptionPaidRoute
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var amount = ""
        @State private var day = Date.distantPast
        @State private var unit: ScopedReference<AccountUnit>?
        @State private var pending: NativeEntryPrepared?
        @State private var message: LocalizedStringKey?
        @State private var ready = false

        var body: some View {
            NativePlanEditor(
                draft: draftValues, title: "Mark as paid", message: message,
                canSave: pending != nil || (unit != nil && !amount.isEmpty), save: save
            ) {
                if let plan, let book = ledger.book {
                    Section {
                        if pending == nil {
                            NativeLifeAmountField(
                                title: "Amount", text: $amount, identifier: "native.subscription.paid.amount")
                            DatePicker(
                                selection: $day, in: dayRange,
                                displayedComponents: .date
                            ) {
                                Text.shell("Date")
                            }
                            .accessibilityIdentifier("native.subscription.paid.date")
                            LumenPicker(selection: $unit) {
                                if unit == nil {
                                    Text.shell("Choose an account").tag(ScopedReference<AccountUnit>?.none)
                                }
                                let units = NativeSubscriptionPayment.units(plan, book: book, currency: route.currency)
                                ForEach(units, id: \.id) { item in
                                    Text(verbatim: name(item, in: book))
                                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: book.spaceID, id: item.id)))
                                }
                            } label: {
                                Text.shell("Account")
                            }
                            .accessibilityIdentifier("native.subscription.paid.account")
                        }
                    } footer: {
                        Text.shell("This adds an expense to the account and links it to the subscription.")
                    }
                } else {
                    Text.shell("Unavailable")
                }
            }
            .onAppear(perform: fill)
        }

        private var dayRange: ClosedRange<Date> {
            let end = NativeFinancialDay.display(today) ?? ledger.now()
            return min(NativeFinancialDay.display(route.due.earliest) ?? end, end)...end
        }

        private func draftValues() -> [AnyHashable] { [amount, day, unit as AnyHashable] }

        private var plan: SubscriptionPlan? {
            ledger.book?.planning.subscriptions.first {
                $0.subscription.id == route.owner && $0.subscription.metadata.state.hasFinancialEffect
            }
        }

        private func name(_ item: AccountUnit, in book: LedgerBook) -> String {
            NativeAccountUnitLabel.textIfInBook(
                for: .init(spaceID: book.spaceID, id: item.id), in: book, hidden: hidden, locale: locale)
                ?? item.currency.code
        }

        private func fill() {
            guard !ready, let plan, let book = ledger.book else { return }
            ready = true
            amount = route.due.amount.map { NativePlanText.input($0, locale: locale) } ?? ""
            day = NativeFinancialDay.display(route.due.day) ?? ledger.now()
            unit = NativeSubscriptionPayment.suggestedUnit(plan, book: book, currency: route.currency)
        }

        private func save() async -> Bool {
            let instant = ledger.instant(referenceDate)
            guard let prepared = pending ?? prepare(at: instant) else { return false }
            message = nil
            if await ledger.commitOnce(prepared.command, expectedBasis: prepared.basis, at: instant) { return true }
            pending = ledger.pendingReview(for: prepared.command.identity.operationID) == nil ? nil : prepared
            if pending != nil {
                message = "The save outcome is unknown. Retry the original command or check its outcome."
            }
            return false
        }

        private func prepare(at instant: Date) -> NativeEntryPrepared? {
            guard let read = ledger.financialRead, let plan else { return nil }
            message = "Enter a valid amount."
            guard let unit, let date = NativeFinancialDay.from(day),
                let money = LocalizedMoneyInput.money(amount, currency: route.currency, locale: locale),
                money.isPositive
            else { return nil }
            do {
                return try NativeSubscriptionPayment.prepare(
                    plan,
                    paid: .init(
                        amount: money, day: min(date, today), unit: unit, today: today,
                        timeZoneIdentifier: TimeZone.current.identifier),
                    read: read, deviceID: ledger.deviceID, at: instant)
            } catch {
                message = nil
                return nil
            }
        }
    }
#endif
