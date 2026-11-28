#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRefundSection: View {
        let session: NativePurchaseSession
        let event: EntityID<LedgerEvent>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @State private var amount = ""
        @State private var credited = ""
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var chosenDate: Date?
        private var date: Date { chosenDate ?? NativeFinancialDay.instant(referenceDate) }
        @State private var saving = false
        @State private var failed = false
        @State private var saved = false
        @State private var unlinked: EntityID<LedgerEvent>?

        var body: some View {
            Section {
                if saved {
                    Text.shell("Refund recorded.")
                } else if unlinked != nil {
                    Text.shell("The refund is recorded, but the review could not be updated.")
                    Button {
                        Task { await link() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .disabled(session.isSaving)
                } else {
                    NativeLifeAmountField(
                        title: "Refund amount", text: $amount, identifier: "native.purchases.refund.amount")
                    if creditCurrency != nil {
                        NativeLifeAmountField(
                            title: "Credited to the account", text: $credited,
                            identifier: "native.purchases.refund.credited")
                    }
                    DatePicker(
                        selection: Binding {
                            date
                        } set: {
                            chosenDate = $0
                        }, displayedComponents: .date
                    ) { Text.shell("Refund date") }
                    Button {
                        Task { await record() }
                    } label: {
                        Text.shell("Record a refund")
                    }
                    .disabled(saving || expense == nil)
                    .accessibilityIdentifier("native.purchases.refund.save")
                    if failed { Text.shell("Use an amount up to the purchase and a date on or after it.") }
                }
            } header: {
                Text.shell("Refund")
            }
            .onAppear(perform: fillRemaining)
        }

        private var expense: LedgerEvent? { ledger.book?.events.first { $0.id == event && $0.metadata.state.isActive } }
        private var earlier: [EntityID<LedgerEvent>] { session.book.review(for: event).refunds }
        private var creditCurrency: Currency? {
            guard let expense, let book = ledger.book else { return nil }
            return NativePurchaseRefund.creditCurrency(of: expense, in: book)
        }

        private func fillRemaining() {
            guard amount.isEmpty, let expense, let book = ledger.book else { return }
            do {
                let remaining = try NativePurchaseRefund.remaining(of: expense, earlier: earlier, in: book)
                guard let money = remaining, !money.isNegative, !money.amount.isZero else { return }
                amount = NativeOverviewInputText.number(money.amount, locale: locale)
            } catch {
                NativeFailureLog.record("refund remaining", error)
            }
        }

        private func record() async {
            guard !saving, let expense, let read = ledger.financialRead, let day = NativeFinancialDay.from(date),
                let currency = expense.components.first(where: { $0.purpose == .expense })?.amount.currency,
                let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale)
            else {
                failed = true
                return
            }
            let command: LedgerCommand
            do {
                command = try NativePurchaseRefund.prepare(
                    of: expense, amount: money,
                    credited: creditCurrency.flatMap {
                        LocalizedMoneyInput.money(credited, currency: $0, locale: locale)
                    }, on: day, read: read, stamp: (ledger.deviceID, Date()), earlier: earlier)
            } catch {
                NativeFailureLog.record("refund prepare", error)
                failed = true
                return
            }
            guard case .event(let refund)? = command.operations.first else {
                failed = true
                return
            }
            saving = true
            defer { saving = false }
            guard await ledger.commitOnce(command, expectedBasis: read.basis, at: Date()) else {
                failed = true
                return
            }
            unlinked = refund.id
            await link()
        }

        private func link() async {
            guard let refund = unlinked else { return }
            let linked = await session.update { book in
                var review = book.review(for: event)
                if !review.refunds.contains(refund) { review.refunds.append(refund) }
                book.update(review)
            }
            if linked {
                unlinked = nil
                saved = true
                failed = false
            }
        }
    }
#endif
