#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Record a refund of a purchase: a separate refund record into the account of the expense, with its payee and
    /// category. The review keeps its answer and is marked refunded, which ends its return reminder.
    struct NativeRefundSection: View {
        let session: NativePurchaseSession
        let event: EntityID<LedgerEvent>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @State private var amount = ""
        @State private var credited = ""
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        /// Nil until the person chooses a day; the form then starts on the day of the book, not of the device clock.
        @State private var chosenDate: Date?
        private var date: Date { chosenDate ?? NativeFinancialDay.instant(referenceDate) }
        @State private var saving = false
        @State private var failed = false
        @State private var saved = false
        /// A refund record that the ledger accepted but the review does not list yet; Retry links it.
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
                    TextField(text: $amount) { Text.shell("Refund amount") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.refund.amount")
                    // Owner decision 2026-11-08: a foreign purchase returns the amount that the bank credited.
                    if creditCurrency != nil {
                        TextField(text: $credited) { Text.shell("Credited to the account") }
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("native.purchases.refund.credited")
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

        /// Starts with the part of the purchase that is not refunded yet.
        private func fillRemaining() {
            guard amount.isEmpty, let expense, let book = ledger.book,
                let money = try? NativePurchaseRefund.remaining(of: expense, earlier: earlier, in: book)
            else { return }
            amount = NativeOverviewInputText.number(money.amount, locale: locale)
        }

        private func record() async {
            guard !saving, let expense, let read = ledger.financialRead, let day = NativeFinancialDay.from(date),
                let currency = expense.components.first(where: { $0.purpose == .expense })?.amount.currency,
                let money = try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale),
                let command = try? NativePurchaseRefund.prepare(
                    of: expense, amount: money,
                    credited: creditCurrency.flatMap {
                        try? LocalizedMoneyInput.parse(credited, currency: $0, locale: locale)
                    }, on: day, read: read, stamp: (ledger.deviceID, Date()), earlier: earlier),
                case .event(let refund)? = command.operations.first
            else {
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

        /// Lists the refund record on the review; without it, the next refund could exceed the purchase.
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
