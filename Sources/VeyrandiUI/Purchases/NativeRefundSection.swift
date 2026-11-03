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
        @State private var date = Date()
        @State private var saving = false
        @State private var failed = false
        @State private var saved = false

        var body: some View {
            Section {
                if saved {
                    Text.shell("Refund recorded.")
                } else {
                    TextField(text: $amount) { Text.shell("Refund amount") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.refund.amount")
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Refund date") }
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
            .onAppear {
                if amount.isEmpty, let money = expense?.components.first(where: { $0.purpose == .expense })?.amount {
                    amount = money.amount.canonicalString.replacingOccurrences(
                        of: ".", with: locale.decimalSeparator ?? ".")
                }
            }
        }

        private var expense: LedgerEvent? { ledger.book?.events.first { $0.id == event && $0.metadata.state.isActive } }

        private func record() async {
            guard let expense, let read = ledger.financialRead, let day = NativeFinancialDay.from(date),
                let currency = expense.components.first(where: { $0.purpose == .expense })?.amount.currency,
                let money = try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale),
                let command = try? NativePurchaseRefund.prepare(
                    of: expense, amount: money, on: day, read: read, stamp: (ledger.deviceID, Date()))
            else {
                failed = true
                return
            }
            saving = true
            defer { saving = false }
            guard await ledger.commit(command, expectedBasis: read.basis, at: Date()) else {
                failed = true
                return
            }
            await session.update { book in
                var review = book.review(for: event)
                review.refunded = true
                book.update(review)
            }
            saved = true
            failed = false
        }
    }
#endif
